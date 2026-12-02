const editMenuLabels = {
  "edit:undo": "撤销",
  "edit:cut": "剪切",
  "edit:copy": "复制",
  "edit:paste": "粘贴",
  "edit:selectall": "全选"
};

// The native hit test checks only the element under the pointer, never its ancestors.
for (const surface of document.$$("body, main, header, nav, section, footer, .bar, .pane-head, .card, .row, .spacer")) {
  surface.setAttribute("data-drag", surface.matches(".settings-content, .info") ? "scroll-area" : "window");
}

document.on("^popuprequest", event => {
  if (event.source?.tag !== "textarea" || event.target.tag !== "menu") return;
  for (const label of event.target.$$("li[command] > label")) {
    const text = editMenuLabels[label.parentElement.getAttribute("command")];
    if (text) label.textContent = text;
  }
});

document.on("^popupdismissed", event => {
  // Sciter can leave keyboard focus on the dismissed edit menu.
  if (event.target.tag === "textarea" && event.source?.tag === "menu" && Window.this.focus === event.source) {
    Window.this.focus = event.target;
  }
});

function setIconLabel(el, label) {
  const states = {"展开原文": "expand", "暂停": "pause", "继续": "play", "已复制": "done"};
  el.setAttribute("aria-label", label);
  el.setAttribute("title", label);
  el.setAttribute("data-glyph", states[label] || el.getAttribute("data-icon"));
}
// Use a single centered label for text and icon buttons at every DPI.
for (const el of document.$$("button[data-action]:not([type=checkbox])")) {
  const label = el.textContent;
  const span = document.createElement("span");
  span.className = "caption";
  if (!el.hasAttribute("data-icon")) span.textContent = label;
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

globalThis.appearance = function(dark, mica) {
  if (dark === "1") document.documentElement.setAttribute("dark", "");
  else document.documentElement.removeAttribute("dark");
  if (mica === "1") document.documentElement.setAttribute("mica", "");
  else document.documentElement.removeAttribute("mica");
  return "";
};
globalThis.focused = () => Window.this.focus?.closest("[id]")?.id || "";
globalThis.hasPopup = () => document.$(":owns-popup") ? "1" : "0";
