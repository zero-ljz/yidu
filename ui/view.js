const icons = { swap: 0xe8ab, collapse: 0xe70e, expand: 0xe70d, speak: 0xe767,
  stop: 0xe71a, clear: 0xe74d, paste: 0xe77f, copy: 0xe8c8, done: 0xe73e, pause: 0xe769, play: 0xe768 };

const editMenuLabels = {
  "edit:undo": "撤销",
  "edit:cut": "剪切",
  "edit:copy": "复制",
  "edit:paste": "粘贴",
  "edit:selectall": "全选"
};

document.on("^popuprequest", event => {
  if (event.source?.tag !== "textarea" || event.target.tag !== "menu") return;
  for (const label of event.target.$$("li[command] > label")) {
    const text = editMenuLabels[label.parentElement.getAttribute("command")];
    if (text) label.textContent = text;
  }
});

function setIconLabel(el, label) {
  const states = {"展开原文": "expand", "暂停": "pause", "继续": "play", "已复制": "done"};
  el.setAttribute("aria-label", label);
  el.setAttribute("title", label);
  el.firstElementChild.textContent = String.fromCodePoint(icons[states[label] || el.getAttribute("data-icon")]);
}
// Use a single centered label for text and icon buttons at every DPI.
for (const el of document.$$("button[data-action]:not([type=checkbox])")) {
  const label = el.textContent;
  const span = document.createElement("span");
  span.className = "caption";
  span.textContent = label;
  el.textContent = "";
  el.appendChild(span);
  if (el.hasAttribute("data-icon")) setIconLabel(el, label);
}

globalThis.field = function(id, op, ...args) {
  const el = document.getElementById(id);
  const value = args[0];
  switch (op) {
    case "value":
      if (el.tag === "button" && el.getAttribute("type") === "checkbox") {
        if (args.length) el.state.checked = value === "1";
        return el.state.checked ? "1" : "0";
      }
      if (args.length) el.value = value;
      return String(el.value ?? "");
    case "options":
      el.innerHTML = "";
      args.forEach((label, i) => {
        const option = document.createElement("option");
        option.setAttribute("value", String(i + 1));
        option.textContent = label;
        el.appendChild(option);
      });
      break;
    case "text":
      if (el.hasAttribute("data-icon")) {
        if (args.length) setIconLabel(el, value);
        return el.getAttribute("aria-label");
      }
      const label = el.$("span.caption") || el;
      if (args.length) label.textContent = value;
      return label.textContent;
    case "visible":
      if (args.length) {
        if (value === "1") el.removeAttribute("hidden");
        else el.setAttribute("hidden", "");
      }
      return el.state.visible ? "1" : "0";
    case "enabled":
      if (args.length) el.state.disabled = value !== "1";
      return el.state.disabled ? "0" : "1";
    case "focus": Window.this.focus = el; break;
    case "select":
      if (+args[1] === -1) el.textarea.selectAll();
      else el.textarea.selectRange(+value, +args[1]);
      break;
    case "selection": return String(el.textarea[value]);
    case "selectedOrAll": return el.textarea.selectionText || el.value;
    case "attr":
      if (args.length === 1) el.removeAttribute(value);
      else el.setAttribute(value, args[1]);
      break;
    case "height": return String(el.state.box("height", "border", "parent"));
    case "measure":
      const measure = document.$("#measure");
      measure.textContent = (el.value || "") + "\u200b";
      measure.style.width = Math.max(40, +value - 22) + "dip";
      return String(Math.ceil(measure.state.box("height", "border", "parent")) + 20);
  }
  return "";
};

globalThis.appearance = function(dark) {
  if (dark === "1") document.documentElement.setAttribute("dark", "");
  else document.documentElement.removeAttribute("dark");
  return "";
};
globalThis.focused = () => Window.this.focus?.closest("[id]")?.id || "";
globalThis.hasPopup = () => document.$(":owns-popup") ? "1" : "0";

if (document.$("body#screen-text")) {
  const pane = document.$(".workspace"), output = document.$("#text");
  function fitScreenText() {
    const content = output.state.box("height", "content", "parent");
    const available = pane.state.box("height", "inner", "parent");
    output.style.height = Math.min(content, available) + "dip";
  }
  pane.on("size", fitScreenText);
  globalThis.setScreenText = text => {
    output.value = text;
    fitScreenText();
    return "";
  };
}
