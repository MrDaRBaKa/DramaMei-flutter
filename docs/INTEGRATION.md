# Flutter, Laravel and external media integration

```mermaid
sequenceDiagram
    participant Mobile as DramaMei Flutter
    participant API as api.dramamei.online (Laravel)
    participant DB as MySQL
    participant Stream as stream.dramamei.online (future delivery)
    Mobile->>API: Authenticate / catalog / wallet / unlock
    API->>DB: Authorize + atomic ledger/entitlement transaction
    DB-->>API: Server balances and entitlements
    API-->>Mobile: Existing v1 JSON contract
    Mobile->>API: POST episode playback with bearer token
    Note over API,Mobile: Currently 503 MEDIA_NOT_CONFIGURED after access checks
    Note over API,Stream: Future signed-media issuance requires verified readiness
    Mobile->>Stream: Future expiring HTTPS URL + byte Range
```

The dashboard (`admin.dramamei.online/admin`) and API share one Laravel codebase, business services and MySQL database. Domain middleware is opt-in for production and preserves local routing. Flutter talks only over the versioned REST contract; it never reads Laravel files or contains database/signing credentials. DNS preserves the app endpoint across hosting IP changes. No deployment, public streaming or SFTP readiness is assumed.

Current Laravel `PlaybackService` authenticates and checks published content, sequential access and existing free/paid entitlements before the intentional 503. Episode catalog resources omit private keys/URLs. Promotional reels have a distinct free catalog and authorization path, never a paid episode unlock. Flutter `ApiVideoSource` fails closed even if an unexpected server returns playback success; future URL parsing/refresh must be implemented and tested together with the provider, not bypassed during separation.

Read-only reference inspected: the separate streaming project's `docs/LARAVEL-INTEGRATION.md`, `docs/STREAMING.md` and reference signer. It defines the canonical path `/media/v1/series/{series_id}/episodes/{episode_id}/{sha256}.mp4`; IDs are positive canonical decimal strings (1-12 digits, no leading zero), digest is 64 lowercase SHA-256 hex characters of the final MP4. Resolve this tuple from trusted server metadata after verified publication/readiness. Existing private media keys/local metadata are not yet a verified Oracle mapping. Upload completion alone is insufficient; the existing private publication receipt is not a public readiness API.

The existing signing contract uses ASCII `decimal_expires + "|" + canonical_path + "|" + secret`, MD5 raw 16-byte output and unpadded base64url. The secret is 64 ASCII lowercase hex characters used directly, never decoded; it stays server-side. Query order is exactly `?st=...&expires=...`, canonical 10-digit UTC expiry, no extra/duplicate parameters. Reference TTL range is 60-3600 seconds, default 900. This documentation does not activate signing, invent endpoints or modify the server. Public deterministic test vectors must never be production secrets.

Future acceptance: map actual series/episode IDs and digest/readiness fields; reuse entitlement/sequence authorization without minting Coins; verify PHP signatures against installed Nginx vectors; agree response URL/expiry schema; validate HTTPS/private origin and allowed media host; test expiry refresh through Laravel on new seek/Range, readiness failures and Android/iOS playback. Ordinary current HTTP JSON errors remain `error.code/message/details`. Stream status responses are separate: 200/206 bytes, 403 invalid signatures, 410 expired, 404 unavailable mapping/file, 405 unsupported method, 416 invalid range and 429 limits. Signed URLs are bearer access until expiry, not DRM or immediate revocation. No transcoding is performed on shared hosting.

Incomplete: production media issuance/refresh, commercial purchases/subscriptions, AdMob reward verification, production mail and store signing. Preserve fail-closed errors until each is actually implemented and independently verified. No original Firebase connection or fallback is required.
