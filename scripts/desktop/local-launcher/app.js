const $=id=>document.getElementById(id);let followTimer=null;let actionWasBusy=false;
document.querySelectorAll(".nav").forEach(button=>button.onclick=()=>{document.querySelectorAll(".nav,.view").forEach(x=>x.classList.remove("active"));button.classList.add("active");$(button.dataset.view).classList.add("active")});
async function request(url,options){const response=await fetch(url,options);return response.json()}
function ports(service){return(service.ports||[]).map(p=>p.external?`${p.external} → ${p.internal}/${p.protocol}`:`${p.internal}/${p.protocol}`).join("<br>")||"—"}
function addresses(service){return(service.ports||[]).map(p=>p.url?`<a href="${p.url}" target="_blank">${p.url}</a>`:p.external?`localhost:${p.external}`:"").filter(Boolean).join("<br>")||"—"}
function serviceCards(services){
  return services.map(service=>{
    const url=(service.ports||[]).map(port=>port.url).find(Boolean);
    const content=`<img src="/api/service-logo?name=${encodeURIComponent(service.name)}" alt="">
      <span class="service-card-copy"><strong>${service.name}</strong><small>${url||"Service interne"}</small></span>
      <span class="service-card-state ${service.state}">${service.state}</span>
      ${url?'<span class="service-card-arrow">↗</span>':""}`;
    return url
      ? `<a class="service-card" href="${url}" target="_blank" title="Ouvrir ${service.name}">${content}</a>`
      : `<article class="service-card internal" title="Aucune interface web exposée">${content}</article>`;
  }).join("");
}
async function refresh(){
  try{
    const data=await request("/api/status");$("overall").textContent=data.overall;$("running").textContent=data.running;$("failed").textContent=data.failed;$("docker").textContent=data.errors.length?"Indisponible":"Actif";$("updated").textContent=new Date().toLocaleTimeString("fr-FR");
    $("services").innerHTML=data.services.map(s=>`<tr><td><b>${s.name}</b></td><td>${s.container||"—"}</td><td><span class="badge ${s.state}">${s.state}</span></td><td>${s.health}</td><td>${ports(s)}</td><td>${addresses(s)}</td></tr>`).join("");
    $("service-cards").innerHTML=serviceCards(data.services);
    const select=$("log-service"),current=select.value;select.innerHTML=data.services.map(s=>`<option>${s.name}</option>`).join("");if(current&&data.services.some(s=>s.name===current))select.value=current
  }catch(error){$("docker").textContent="Erreur";$("output").textContent=error}
}
async function actionState(){const data=await request("/api/action");const ready=`GG-Project ${document.body.dataset.mode==="prod"?"Prod":"Local"} prêt.`;const output=data.output||(data.busy?"Commande en cours…":ready);const state=data.busy?"EN COURS":data.returncode===0?"TERMINÉ":data.returncode==null?"":"ÉCHEC";$("command").textContent=data.command||"Prêt";$("output").textContent=output;$("command-state").textContent=state;$("tool-command").textContent=data.command||"Prêt";$("tool-output").textContent=output;$("tool-state").textContent=state;document.querySelectorAll(".run").forEach(x=>x.disabled=data.busy);if(actionWasBusy&&!data.busy)refresh();actionWasBusy=data.busy}
document.querySelectorAll(".run").forEach(button=>button.onclick=async()=>{const prod=document.body.dataset.mode==="prod";if(button.dataset.action==="down"&&!confirm(`Arrêter les services GG-Project ${prod?"PROD":""} ?`))return;if(prod&&["up","up-front"].includes(button.dataset.action)&&!confirm("Démarrer GG-Project en PRODUCTION ?"))return;const response=await request(`/api/run/${button.dataset.action}`,{method:"POST"});if(response.accepted)actionWasBusy=true;else $("tool-output").textContent="Impossible de lancer la commande : une autre action est déjà en cours.";await actionState()});
$("refresh").onclick=refresh;$("quit").onclick=async()=>{const mode=document.body.dataset.mode==="prod"?"Prod":"Local";if(confirm(`Fermer GG-Project ${mode} ?`)){await request("/api/quit",{method:"POST"});window.close()}};$("open-all").onclick=async()=>{const data=await request("/api/open-all",{method:"POST"});const failures=data.results.filter(x=>!x.opened);if(failures.length)$("output").textContent=failures.map(x=>`${x.url}: ${x.error||"ouverture impossible"}`).join("\n")};
document.addEventListener("click",async event=>{const link=event.target.closest('a[href^="http://"],a[href^="https://"]');if(!link)return;event.preventDefault();const result=await request(`/api/open-url?url=${encodeURIComponent(link.href)}`,{method:"POST"});if(!result.opened)$("output").textContent=result.error||"Ouverture dans Firefox impossible."});
async function loadLogs(){const service=encodeURIComponent($("log-service").value),lines=$("log-lines").value;const data=await request(`/api/logs?service=${service}&lines=${lines}`);$("log-output").textContent=data.output||data.error||"Aucun log.";$("log-output").scrollTop=$("log-output").scrollHeight}
$("load-logs").onclick=loadLogs;$("follow").onclick=()=>{clearInterval(followTimer);loadLogs();followTimer=setInterval(loadLogs,2000)};$("stop-follow").onclick=()=>{clearInterval(followTimer);followTimer=null};$("copy-logs").onclick=()=>navigator.clipboard.writeText($("log-output").textContent);
refresh();actionState();setInterval(actionState,1200);
