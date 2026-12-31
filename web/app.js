"use strict";

const LABELS = {
  rest: "休止", constant: "1C定電流放電", pulse: "パルス放電",
  urban: "市街地走行を模した加減速", cold: "低温（-10 °C）", hot: "高温（45 °C）",
};
const $ = (id) => document.getElementById(id);
const fmt = (v, digits = 2) => (v === null ? "—" : v.toFixed(digits));

/* ---------- 部品 ---------- */

function html(tag, props = {}, ...children) {
  const node = Object.assign(document.createElement(tag), props);
  node.append(...children);
  return node;
}

function svg(tag, attrs = {}, text) {
  const node = document.createElementNS("http://www.w3.org/2000/svg", tag);
  for (const [k, v] of Object.entries(attrs)) node.setAttribute(k, v);
  if (text !== undefined) node.textContent = text;
  return node;
}

function key(color, kind = "") {
  const node = html("span", { className: `key ${kind}` });
  node.style.background = `var(--${color})`;
  return node;
}

function ticks(min, max, count = 5) {
  const raw = (max - min) / count;
  const base = 10 ** Math.floor(Math.log10(raw));
  const step = [1, 2, 5, 10].map((m) => m * base).find((s) => s >= raw);
  const out = [];
  for (let v = Math.ceil(min / step) * step; v <= max + step * 1e-6; v += step) out.push(v);
  return { values: out, digits: Math.max(0, -Math.floor(Math.log10(step) + 1e-9)) };
}

function showTooltip(x, y, title, rows) {
  const tip = $("tooltip");
  tip.replaceChildren(html("div", { className: "muted" }, title));
  for (const r of rows) {
    tip.append(html("div", {}, ...(r.color ? [key(r.color)] : []),
      html("strong", {}, r.value), ` ${r.name}`));
  }
  tip.hidden = false;
  const box = tip.getBoundingClientRect();
  tip.style.left = `${Math.max(8, x + 14 + box.width > innerWidth ? x - 14 - box.width : x + 14)}px`;
  tip.style.top = `${Math.max(8, Math.min(y - box.height / 2, innerHeight - box.height - 8))}px`;
}
const hideTooltip = () => { $("tooltip").hidden = true; };

function dataTable(headers, rows) {
  const row = (tag, cells) => html("tr", {}, ...cells.map((c) => html(tag, {}, String(c))));
  return html("details", {}, html("summary", {}, "数値を表で見る"),
    html("div", { className: "scroll" }, html("table", {},
      html("thead", {}, row("th", headers)),
      html("tbody", {}, ...rows.map((r) => row("td", r))))));
}

/* 図の枠（題名・凡例・表）を作り、幅が変わるたびに描き直す */
function figure(id, title, legend, table, draw) {
  const plot = svg("svg", { role: "img", "aria-label": title });
  $(id).replaceChildren(html("figure", {},
    html("figcaption", {}, title),
    html("div", { className: "legend" },
      ...legend.map((l) => html("span", {}, key(l.color, l.kind), l.name))),
    plot, table));
  let last = 0;
  new ResizeObserver(() => {
    const width = Math.round(plot.clientWidth);
    if (width === last || width === 0) return;
    last = width;
    plot.replaceChildren();
    draw(plot, width);
  }).observe(plot);
}

function axes(plot, width, height, m, yDomain, y) {
  plot.setAttribute("height", height);
  plot.setAttribute("viewBox", `0 0 ${width} ${height}`);
  const t = ticks(...yDomain);
  for (const v of t.values) {
    plot.append(svg("line", { class: "grid", x1: m.left, x2: width - m.right, y1: y(v), y2: y(v) }),
      svg("text", { x: m.left - 8, y: y(v) + 4, "text-anchor": "end" }, v.toFixed(t.digits)));
  }
}

function refLines(plot, refs, width, m, y) {
  for (const r of refs) {
    plot.append(svg("line", { class: "ref", x1: m.left, x2: width - m.right, y1: y(r.value), y2: y(r.value) }),
      svg("text", { class: "halo", x: width - m.right, y: y(r.value) - 6, "text-anchor": "end" }, r.name));
  }
}

/* ---------- 折れ線グラフ ---------- */

function lineChart(id, o) {
  const { time, series, band, refs = [], marks = [], digits = 2, height = 240 } = o;
  const m = { top: 20, right: 20, bottom: 40, left: 48 };
  const legend = series.length > 1 || band ? series.map((s) => ({ ...s })) : [];
  if (band) legend.push({ name: band.name, color: band.color, kind: "area" });

  const headers = ["時間 [s]", ...series.map((s) => s.name), ...(band ? ["下限", "上限"] : [])];
  const rows = time.map((t, i) => [t, ...series.map((s) => fmt(s.values[i], digits)),
    ...(band ? [fmt(band.lo[i], digits), fmt(band.hi[i], digits)] : [])]);

  figure(id, o.title, legend, dataTable(headers, rows), (plot, width) => {
    const x = (t) => m.left + (t / time.at(-1)) * (width - m.left - m.right);
    const y = (v) => height - m.bottom
      - ((v - o.domain[0]) / (o.domain[1] - o.domain[0])) * (height - m.top - m.bottom);
    const path = (values) => values.map((v, i) =>
      `${i ? "L" : "M"}${x(time[i]).toFixed(1)},${y(v).toFixed(1)}`).join("");

    axes(plot, width, height, m, o.domain, y);
    for (const t of ticks(0, time.at(-1)).values) {
      plot.append(svg("text", { x: x(t), y: height - m.bottom + 18, "text-anchor": "middle" }, t));
    }
    plot.append(svg("text", { x: (m.left + width - m.right) / 2, y: height - 4, "text-anchor": "middle" }, "時間 [s]"));

    if (band) {
      const clip = (v) => Math.min(o.domain[1], Math.max(o.domain[0], v));
      const back = band.lo.map((v, i) => `L${x(time[i]).toFixed(1)},${y(clip(v)).toFixed(1)}`).reverse().join("");
      plot.append(svg("path", { d: `${path(band.hi.map(clip))}${back}Z`, fill: `var(--${band.color})`, opacity: .15 }));
    }
    refLines(plot, refs, width, m, y);
    for (const s of series) {
      const line = svg("path", { class: "line", d: path(s.values), stroke: `var(--${s.color})` });
      if (s.width) line.style.strokeWidth = s.width;
      plot.append(line);
    }
    for (const k of marks) {
      plot.append(svg("line", { class: "cross", x1: x(k.time), x2: x(k.time), y1: m.top, y2: height - m.bottom }),
        svg("text", { class: "strong halo", x: x(k.time) + 6, y: m.top + 10 }, k.name));
    }

    /* 十字線：マウス、タッチ、矢印キーで値を読む */
    const cross = svg("line", { class: "cross", y1: m.top, y2: height - m.bottom, visibility: "hidden" });
    const hit = svg("rect", { class: "hit", x: m.left, y: m.top, tabindex: 0,
      width: width - m.left - m.right, height: height - m.top - m.bottom,
      role: "slider", "aria-label": `${o.title}の時刻`, "aria-valuemin": 0, "aria-valuemax": time.at(-1), "aria-valuenow": 0 });
    let index = 0;
    const read = (i, clientY) => {
      index = Math.max(0, Math.min(time.length - 1, i));
      cross.setAttribute("x1", x(time[index]));
      cross.setAttribute("x2", x(time[index]));
      cross.setAttribute("visibility", "visible");
      const values = series.map((s) => ({ name: s.name, color: s.color, value: fmt(s.values[index], digits) }));
      hit.setAttribute("aria-valuenow", time[index]);
      hit.setAttribute("aria-valuetext", `${time[index]}秒 ${values.map((v) => `${v.name} ${v.value}`).join("、")}`);
      const box = plot.getBoundingClientRect();
      showTooltip(box.left + x(time[index]), clientY ?? box.top + height / 2, `${time[index]} 秒`, values);
    };
    const leave = () => { cross.setAttribute("visibility", "hidden"); hideTooltip(); };
    hit.addEventListener("pointermove", (e) => {
      const ratio = (e.clientX - plot.getBoundingClientRect().left - m.left) / (width - m.left - m.right);
      read(Math.round(ratio * (time.length - 1)), e.clientY);
    });
    hit.addEventListener("pointerleave", leave);
    hit.addEventListener("focus", () => { if (hit.matches(":focus-visible")) read(index); });
    hit.addEventListener("blur", leave);
    hit.addEventListener("keydown", (e) => {
      const step = { ArrowRight: 1, ArrowLeft: -1, ArrowUp: 1, ArrowDown: -1, PageUp: 10, PageDown: -10 }[e.key];
      if (!step) return;
      e.preventDefault();
      read(index + step);
    });
    plot.append(cross, hit);
  });
}

/* ---------- 棒グラフ（改善前後） ---------- */

function robustChart(data) {
  const title = "300秒以降の最大誤差 [ポイント]";
  const series = [
    { name: "改善前（EKF）", color: "s2", field: "beforePct" },
    { name: "改善後（反復EKF）", color: "s1", field: "afterPct" },
  ];
  const height = 280;
  const m = { top: 24, right: 20, bottom: 44, left: 48 };
  const table = dataTable(["実際の初期SOC [%]", "改善前", "改善後"],
    data.map((d) => [d.initialSocPct, fmt(d.beforePct), fmt(d.afterPct)]));

  figure("chart-robust", title, series.map((s) => ({ ...s, kind: "bar" })), table, (plot, width) => {
    const domain = [0, 35];
    const y = (v) => height - m.bottom - (v / domain[1]) * (height - m.top - m.bottom);
    const slot = (width - m.left - m.right) / data.length;
    const bar = Math.min(24, slot * 0.36);
    axes(plot, width, height, m, domain, y);

    data.forEach((d, i) => {
      const center = m.left + slot * (i + 0.5);
      series.forEach((s, j) => {
        const left = center + (j ? 1 : -1 - bar);
        const top = y(d[s.field]);
        const r = Math.min(4, y(0) - top);
        plot.append(svg("path", { fill: `var(--${s.color})`,
          d: `M${left},${y(0)}V${top + r}q0,${-r} ${r},${-r}h${bar - 2 * r}q${r},0 ${r},${r}V${y(0)}Z` }));
      });
      if (d.beforePct > 2 && slot > 34) {
        plot.append(svg("text", { class: "strong halo", x: center - 1 - bar / 2, y: y(d.beforePct) - 6, "text-anchor": "middle" }, fmt(d.beforePct, 1)));
      }
      plot.append(svg("text", { x: center, y: height - m.bottom + 18, "text-anchor": "middle" }, d.initialSocPct));
    });
    refLines(plot, [{ value: 1, name: "目標 1" }], width, m, y);
    plot.append(svg("text", { x: (m.left + width - m.right) / 2, y: height - 4, "text-anchor": "middle" }, "実際の初期SOC [%]（推定の初期値は70%）"));

    data.forEach((d, i) => {
      const rows = series.map((s) => ({ name: s.name, color: s.color, value: fmt(d[s.field]) }));
      const hit = svg("rect", { class: "hit", x: m.left + slot * i, y: m.top, width: slot, height: height - m.top - m.bottom,
        tabindex: 0, role: "img", "aria-label": `初期SOC ${d.initialSocPct}%：${rows.map((r) => `${r.name} ${r.value}`).join("、")}` });
      const show = (cx, cy) => showTooltip(cx, cy, `初期SOC ${d.initialSocPct}%`, rows);
      hit.addEventListener("pointermove", (e) => show(e.clientX, e.clientY));
      hit.addEventListener("pointerleave", hideTooltip);
      hit.addEventListener("focus", () => {
        const box = hit.getBoundingClientRect();
        if (hit.matches(":focus-visible")) show(box.left + box.width / 2, box.top + box.height / 2);
      });
      hit.addEventListener("blur", hideTooltip);
      plot.append(hit);
    });
  });
}

/* ---------- 画面の組み立て ---------- */

function renderQuality(tests, advisor, sim) {
  const c = tests.coverage;
  const worst = Math.max(...sim.scenarios.summary.map((s) => s.maxErrorPct));
  const tiles = [
    ["テスト", `${tests.passed} / ${tests.total}`, tests.failed ? `✕ ${tests.failed}件が不合格` : "✓ すべて合格"],
    ["MC/DCカバレッジ", c.mcdc === null ? "—" : `${c.mcdc}%`,
      `関数 ${c.function ?? "—"}%、ステートメント ${c.statement ?? "—"}%、判定 ${c.decision ?? "—"}%、条件 ${c.condition ?? "—"}%`],
    ["JMAAB規約の指摘", `${advisor.issues}件`, `${advisor.models}モデル、${advisor.checks}項目を確認`],
    ["SOC推定の最大誤差", fmt(worst), "ポイント（6シナリオ中、目標は1以内）"],
  ];
  $("tiles").replaceChildren(...tiles.map(([name, value, note]) => html("div", {},
    html("dt", {}, name), html("dd", { className: "value" }, value), html("dd", { className: "note" }, note))));

  const when = new Date(tests.meta.generatedAt).toLocaleString("ja-JP", { dateStyle: "medium", timeStyle: "short" });
  $("build").textContent = `更新 ${when}、MATLAB ${tests.meta.release}、コミット ${tests.meta.commit.slice(0, 7) || "なし"}`;
}

function renderScenario(sim, name) {
  const s = sim.scenarios.series.find((v) => v.name === name);
  const r = sim.scenarios.summary.find((v) => v.name === name);
  $("scenario-result").textContent =
    `最大誤差 ${fmt(r.maxErrorPct, 3)} ポイント、RMSE ${fmt(r.rmsePct, 3)} ポイント、±3σに収まった割合 ${fmt(100 * r.within3Sigma, 0)}%`;

  const low = Math.floor(Math.min(...s.socTrue) / 5) * 5 - 5;
  lineChart("chart-soc", {
    title: "SOC [%]", time: s.time, domain: [low, 100], height: 280,
    series: [
      { name: "真値", color: "truth", values: s.socTrue, width: 7 },
      { name: "推定値", color: "s1", values: s.socEst },
    ],
    band: { name: "推定の±3σ", color: "s1",
      lo: s.socEst.map((v, i) => v - 3 * s.socStd[i]), hi: s.socEst.map((v, i) => v + 3 * s.socStd[i]) },
  });
  lineChart("chart-error", {
    title: "推定誤差 [ポイント]", time: s.time, domain: [-1.2, 1.2], digits: 3,
    series: [{ name: "推定値 − 真値", color: "s1", values: s.socEst.map((v, i) => v - s.socTrue[i]) }],
    refs: [{ value: 1, name: "目標 +1" }, { value: -1, name: "目標 −1" }],
  });
  lineChart("chart-current", {
    title: "電流 [A]（放電が正）", time: s.time, domain: [-2, 5],
    series: [{ name: "電流", color: "s1", values: s.current }],
  });
}

function renderProtection(p) {
  $("protect-text").textContent = `SOC 5%から5 Aで放電し続けた場合です。${fmt(p.crossTimeS, 1)}秒に電圧が${p.faultV} Vを下回り、`
    + `その${fmt(p.tripTimeS - p.crossTimeS, 1)}秒後に異常と確定してコンタクタを開きます（許容は0.8秒以内）。`
    + "電圧の波形は、遮断後も放電が続いたと仮定した値です。";
  lineChart("chart-protect", {
    title: "セル電圧 [V]", time: p.time, domain: [2.8, 3.2], digits: 3,
    series: [{ name: "セル電圧", color: "s1", values: p.voltage }],
    refs: [{ value: p.warnV, name: `警告 ${p.warnV} V` }, { value: p.faultV, name: `異常 ${p.faultV} V` }],
    marks: [{ time: p.tripTimeS, name: `${fmt(p.tripTimeS, 1)}秒 遮断` }],
  });
}

function renderBalancing(b) {
  $("balance-text").textContent = `電圧の高いセルを抵抗で放電し、4セルのSOCのばらつきを${fmt(b.spreadPct[0], 1)}ポイントから${fmt(b.spreadPct.at(-1))}ポイントに縮めます。`;
  lineChart("chart-cells", {
    title: "各セルのSOC [%]", time: b.time, domain: [83.5, 87.5],
    series: [0, 1, 2, 3].map((c) => ({ name: `セル${c + 1}`, color: `s${c + 1}`, values: b.socPct.map((row) => row[c]) })),
  });
  lineChart("chart-spread", {
    title: "SOCのばらつき [ポイント]", time: b.time, domain: [0, 3.5],
    series: [{ name: "最大 − 最小", color: "s1", values: b.spreadPct }],
    refs: [{ value: 1, name: "目標 1" }],
  });
}

async function load(name) {
  const res = await fetch(`data/${name}.json`, { cache: "no-cache" });
  if (!res.ok) throw new Error(`${name}.json: ${res.status}`);
  return res.json();
}

async function main() {
  try {
    const [tests, advisor, sim] = await Promise.all(["tests", "model-advisor", "simulation"].map(load));
    $("message").hidden = true;
    $("content").hidden = false;
    renderQuality(tests, advisor, sim);
    const select = $("scenario");
    select.replaceChildren(...sim.scenarios.summary.map((s) => html("option", { value: s.name }, LABELS[s.name] ?? s.name)));
    select.value = "urban";
    select.addEventListener("change", () => renderScenario(sim, select.value));
    renderScenario(sim, select.value);
    robustChart(sim.robustness);
    renderProtection(sim.protection);
    renderBalancing(sim.balancing);
  } catch (err) {
    console.error(err);
    $("content").hidden = true;
    $("message").hidden = false;
    $("message").textContent = "データを読み込めませんでした。時間をおいて再読み込みしてください。";
  }
}
main();
