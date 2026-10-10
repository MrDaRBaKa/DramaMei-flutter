package com.dramamei.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import android.os.Build
import android.view.WindowInsets
import android.view.WindowInsetsController
import java.security.KeyStore
import java.security.MessageDigest
import java.util.concurrent.Executors
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterActivity() {
    private var immersivePlayer = false
    private fun playerSystemUi(active: Boolean) {
        immersivePlayer = active
        if (Build.VERSION.SDK_INT >= 30) {
            window.insetsController?.let { controller ->
                if (active) {
                    controller.systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                    controller.hide(WindowInsets.Type.systemBars())
                } else {
                    controller.show(WindowInsets.Type.systemBars())
                }
            }
        }
    }
    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus && immersivePlayer) playerSystemUi(true)
    }
    private val secureExecutor = Executors.newSingleThreadExecutor()
    override fun onDestroy() { secureExecutor.shutdown(); super.onDestroy() }
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Insets controller supports immersive playback while retaining modern
        // edge-to-edge layout; Flutter's legacy systemUiVisibility is ignored
        // on newer Android targets. Secure-session channel remains independent.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dramamei/player-ui").setMethodCallHandler { call, result ->
            when (call.method) {
                "enter" -> { playerSystemUi(true); result.success(null) }
                "exit" -> { playerSystemUi(false); result.success(null) }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dramamei/secure-session").setMethodCallHandler { call, result ->
            val namespace = call.argument<String>("namespace")
            if (namespace == null || namespace.length > 512) { result.error("SECURE_STORAGE", "Invalid namespace", null); return@setMethodCallHandler }
            secureExecutor.execute {
                try {
                    val keyName = MessageDigest.getInstance("SHA-256").digest(namespace.toByteArray()).joinToString("") { "%02x".format(it) }
                    val alias = "dramamei.api.$keyName"
                    val preferences = getSharedPreferences("dramamei_secure_sessions", MODE_PRIVATE)
                    val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
                    fun key(): SecretKey {
                        val existing = keyStore.getKey(alias, null) as? SecretKey
                        if (existing != null) return existing
                        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
                        generator.init(KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                            .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).setKeySize(256).build())
                        return generator.generateKey()
                    }
                    val answer: Any? = when (call.method) {
                        "read" -> preferences.getString(keyName, null)?.let { encoded ->
                            val parts = encoded.split(":")
                            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                            cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, Base64.decode(parts[0], Base64.NO_WRAP)))
                            cipher.updateAAD(namespace.toByteArray())
                            String(cipher.doFinal(Base64.decode(parts[1], Base64.NO_WRAP)), Charsets.UTF_8)
                        }
                        "write" -> {
                            val value = call.argument<String>("value") ?: throw IllegalArgumentException()
                            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                            cipher.init(Cipher.ENCRYPT_MODE, key())
                            cipher.updateAAD(namespace.toByteArray())
                            val encrypted = cipher.doFinal(value.toByteArray(Charsets.UTF_8))
                            val encoded = Base64.encodeToString(cipher.iv, Base64.NO_WRAP) + ":" + Base64.encodeToString(encrypted, Base64.NO_WRAP)
                            check(preferences.edit().putString(keyName, encoded).commit())
                            null
                        }
                        "clear" -> { check(preferences.edit().remove(keyName).commit()); if (keyStore.containsAlias(alias)) keyStore.deleteEntry(alias); null }
                        else -> throw IllegalArgumentException()
                    }
                    runOnUiThread { result.success(answer) }
                } catch (_: Exception) { runOnUiThread { result.error("SECURE_STORAGE", "Secure session storage unavailable", null) } }
            }
        }
    }
}
