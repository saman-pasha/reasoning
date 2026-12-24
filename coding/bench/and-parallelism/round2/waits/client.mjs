// two requests of one client with a tool run of 3 s between them, as an agent makes them; a failed one again after 2 s
const url=`http://127.0.0.1:${process.argv[2]}/v1/chat/completions`, t00=Date.now();
const ask=async(n)=>{ const t=Date.now();
  try { const r=await fetch(url,{method:'POST',headers:{'content-type':'application/json',authorization:'Bearer t','x-opencode-session':'ses_w1','x-coding-reasoning':'off'},
      body:JSON.stringify({model:'python',stream:process.argv[3]==='stream',tools:[{type:'function',function:{name:'bash',parameters:{type:'object'}}}],messages:[{role:'user',content:'What is there?'}]})});
    const b=await r.text(); console.log(`  request ${n}: ${r.status}, ${b.length} characters, after ${((Date.now()-t)/1000).toFixed(2)} s`); return true }
  catch(e){ console.log(`  request ${n}: FAILED after ${((Date.now()-t)/1000).toFixed(1)} s: ${e.name} ${e.code??''} ${String(e.message).slice(0,80)} ${e.cause?.code??''}`); return false } };
const wait=ms=>new Promise(r=>setTimeout(r,ms));
await ask(1); await wait(3000); const t=Date.now();
if(!await ask(2)){ await wait(2000); await ask('2 again') }
console.log(`  the agent's second step began ${((Date.now()-t)/1000).toFixed(1)} s after its tool had ended`); process.exit(0);
