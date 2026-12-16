"use strict";
const control = id => document.getElementById(id);
const [metrics, trials] = JSON.parse(control("observations").textContent);
const body = control("rows").rows;

function update() {
    const a = control("left").value;
    const b = control("right").value;
    const scene = control("scene").value;
    const select = control("metric");
    const same = a === b;
    const available = Object.assign({}, ...trials.filter(t => t[0] === scene).flatMap(t => t.slice(3)));
    for (const item of select.options) item.disabled = !(item.value in available);
    if (!(select.value in available)) select.value = "screenOrder";
    const key = select.value;
    control("bookmark").href = "workers.html?left=" + encodeURIComponent(a) +
        "&right=" + encodeURIComponent(b) + "&scene=" + encodeURIComponent(scene) +
        "&metric=" + encodeURIComponent(key);
    const [,denominator,detail] = metrics[key];
    const unit = denominator ? "" : key === "lullGain" ? " m" : " s";
    control("explain").textContent = detail;
    const names = same ? ["Base", "Head"] : [a,b];
    control("lh").textContent = names[0];
    control("rh").textContent = names[1];
    const sums = [[0,0],[0,0]];
    const sign = [0,0,0];
    let n = 0;
    const format = ([value,count]) => count ? (denominator ? value+" / "+count : value.toFixed(2)+unit+
        (key === "matchedMean10" ? " ("+count+")" : "")) : "—";
    trials.forEach(([code,left,right,base,head], index) => {
        const row = body[index];
        row.hidden = code !== scene || ![a,b].includes(left) || ![a,b].includes(right);
        if (row.hidden) return;
        const direct = same || left !== right;
        if (direct) n++;
        const pair = left === a || left === right ? [base,head] : [head,base];
        const totals = [];
        pair.forEach((side,j) => {
            const [value,count] = side[key] || [0,0];
            const cell = row.cells[2+j];
            cell.textContent = (direct ? "" : ["base ","head "][j]) + format([value,count]);
            if (denominator && count) {
                const rail = document.createElement("span");
                rail.className = "rail";
                const bar = document.createElement("span");
                bar.style.width = (100*value/count)+"%";
                rail.append(bar);
                cell.append(rail);
            }
            if (direct && count) {
                sums[j][0] += denominator ? value : value*count;
                sums[j][1] += count;
            }
            totals.push(count ? value : null);
        });
        const gap = row.cells[4];
        if (totals.includes(null)) {
            gap.textContent = "—";
        } else {
            const change = totals[1] - totals[0];
            gap.textContent = (change>0 ? "+" : "") + (denominator ? change : change.toFixed(3)+unit);
            if (direct) sign[Math.sign(change)+1]++;
        }
    });
    const scores = control("scores");
    scores.replaceChildren();
    function summary(name,value) {
        const box = document.createElement("article");
        box.textContent = name;
        const number = document.createElement("b");
        number.textContent = value;
        box.append(number);
        scores.append(box);
    }
    sums.forEach(([total,count],i) => summary(names[i],format([denominator ? total : total/count,count])));
    summary("Lower / equal / higher",sign.join(" / "));
    control("notes").textContent = (same ? n+" control pairs. " :
        n+" direct pairs. Controls below compare base with head and stay outside these totals. ") +
        "Signs count workers where the second value is lower, equal or higher. For counts compare raw totals. " +
        "Missing comparisons have no sign.";
}
const query = typeof location === "undefined" ? null : new URLSearchParams(location.search);
for (const key of ["left","right","scene","metric"]) {
    const menu = control(key);
    if (query && Array.from(menu.options).some(item => item.value===query.get(key))) {
        menu.value = query.get(key);
    }
    menu.addEventListener("change",update);
}
update();
