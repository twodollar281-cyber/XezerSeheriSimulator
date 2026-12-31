(() => {
  "use strict";
  const $=id=>document.getElementById(id);
  $("play").addEventListener("click",()=>window.XezerGame?.start());
  $("pause").addEventListener("click",()=>window.XezerGame?.pause());
  document.querySelectorAll("[data-key]").forEach(button=>{
    const key=button.dataset.key;
    button.addEventListener("pointerdown",e=>{e.preventDefault();button.setPointerCapture(e.pointerId);window.XezerGame?.keyDown(key);});
    const release=()=>window.XezerGame?.keyUp(key);
    button.addEventListener("pointerup",release);button.addEventListener("pointercancel",release);button.addEventListener("lostpointercapture",release);
  });
})();