// Local acceptance check against the already-installed app, with no Flutter build.
const fs=require('node:fs');
const path=require('node:path');
const assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const {chromium}=require(process.env.ADMIN_PLAYWRIGHT_MODULE || 'playwright');
let reviewStage='local configuration';
let failedStage;
(async()=>{
 const root=path.resolve(__dirname,'../..');
 const base=process.env.ADMIN_TEST_URL || 'http://127.0.0.1:8001';
 assert(['127.0.0.1','localhost'].includes(new URL(base).hostname));
 const fixtureFile=path.resolve(root,process.env.LOCAL_FIXTURE_FILE || 'build/phase2c-local-fixture.json');
 assert(path.dirname(fixtureFile)===path.join(root,'build') && /^phase2c-local-fixture(?:-\d+)?\.json$/.test(path.basename(fixtureFile)));
 const fixture=JSON.parse(fs.readFileSync(fixtureFile,'utf8'));
 assert(/^phase2c-\d+@(?:dramamei|shortigo)\.invalid$/.test(fixture.FIXTURE_EMAIL));
 assert(/^\d+$/.test(fixture.FIXTURE_SERIES));
 const series=await fetch(base+'/api/v1/series/'+fixture.FIXTURE_SERIES).then(r=>r.json());
 assert.equal(series.data.title,fixture.FIXTURE_TITLE);
 const credentials=JSON.parse(fs.readFileSync(process.env.ADMIN_CREDENTIALS_FILE || path.join(root,'build/phase2b-admin-local.json'),'utf8').replace(/^\uFEFF/,''));
 const adb=process.env.ADB_EXECUTABLE || 'adb';
 const device=process.env.ANDROID_DEVICE || 'emulator-5554';assert(/^emulator-\d+$/.test(device));
 const remote='/sdcard/dramamei-phase2d-refresh-'+Date.now()+'.xml';
 const run=(...args)=>execFileSync(adb,['-s',device,...args],{stdio:['ignore','pipe','pipe']});
 const pause=ms=>new Promise(resolve=>setTimeout(resolve,ms));
 const dump=()=>{run('shell','uiautomator','dump',remote);return run('exec-out','cat',remote).toString('utf8');};
 const tap=(xml,label)=>{
  // Flutter merges a card's title and episode count into one accessibility label.
  const node=xml.match(/<node\b[^>]*>/g)?.find(n=>n.includes('text="'+label+'"') || n.includes('content-desc="'+label));
  assert(node,'Expected local mobile control is missing.');
  const bounds=node.match(/bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"/);assert(bounds);
  run('shell','input','tap',String(Math.round((+bounds[1]+ +bounds[3])/2)),String(Math.round((+bounds[2]+ +bounds[4])/2)));
 };
 const browser=await chromium.launch({executablePath:process.env.ADMIN_BROWSER_EXECUTABLE,headless:true});
 const context=await browser.newContext();const external=[];
 await context.route('**/*',route=>{const uri=new URL(route.request().url());if(uri.origin===new URL(base).origin || uri.protocol==='data:')return route.continue();external.push(uri.origin);return route.abort();});
 const page=await context.newPage();let changed=false;let openedDetails=false;
 const save=async(description)=>{
  await page.goto(base+'/admin/series/'+fixture.FIXTURE_SERIES+'/edit');
  await page.locator('[name="description"]').fill(description);
  await Promise.all([page.waitForNavigation(),page.locator('button[type="submit"]').click()]);
 };
 try {
  reviewStage='Discover readiness';
  let before='';for(let attempt=0;attempt<8;attempt++){before=dump();if(before.includes('Refresh catalog'))break;await pause(300);}
  assert(before.includes('Refresh catalog') && !before.includes('text="Sign in"'));
  reviewStage='administrator login';
  await page.goto(base+'/admin/login');
  await page.locator('#email').fill(credentials.email);await page.locator('#password').fill(credentials.password);
  await Promise.all([page.waitForURL('**/admin'),page.locator('form[action$="/admin/login"] button[type="submit"]').click()]);
  const marker='Fictional admin update verified without rebuilding '+Date.now();
  reviewStage='fictional admin update';
  await save(marker);changed=true;
  tap(dump(),'Refresh catalog');await pause(1200);
  reviewStage='opening updated series';
  let catalog=dump();
  for(let i=0;i<12 && !catalog.includes(fixture.FIXTURE_TITLE);i++){run('shell','input','swipe','540','1680','540','600','400');await pause(400);catalog=dump();}
  tap(catalog,fixture.FIXTURE_TITLE);openedDetails=true;await pause(1200);
  let xml='';for(let attempt=0;attempt<8;attempt++){xml=dump();if(xml.includes(marker))break;await pause(300);}
  assert(xml.includes(marker),'The running app did not retrieve the admin update.');
  reviewStage='screenshot';
  fs.mkdirSync(path.join(root,'build/screenshots/phase2d/integration'),{recursive:true});
  fs.writeFileSync(path.join(root,'build/screenshots/phase2d/integration/api-admin-refresh.png'),run('exec-out','screencap','-p'));
  assert.equal(external.length,0);
 } catch(error) { failedStage=reviewStage;throw error; } finally {
  try {
   if(changed) { reviewStage='restoring fictional description';await save(series.data.description || ''); }
   if(openedDetails) { tap(dump(),'Discover');await pause(600); }
  } finally { await browser.close(); }
 }
 const restored=await fetch(base+'/api/v1/series/'+fixture.FIXTURE_SERIES).then(r=>r.json());
 reviewStage='restoration readback';
 assert.equal(restored.data.description,series.data.description);
 console.log('Live admin-to-mobile refresh passed on the installed app without a Flutter rebuild; fictional description restored.');
})().catch(()=>{console.error('Live local admin refresh failed at '+(failedStage || reviewStage)+'. No credentials were printed.');process.exitCode=1;});
