/**
 * 生成历法对照基准数据（基准实现：lunar-javascript）
 *
 * 输出两份 TSV，列格式一致：
 *   公历年 月 日 时 | 农历年 月 日 是否闰月 | 年柱 月柱 日柱 时柱 | 时辰支 旬空1 旬空2
 * 干支与地支均为序号（干支 0–59，地支 0–11）。
 *
 *   golden/lifa-day.tsv   1900-02-01 ~ 2100-12-31 每一天（取午时）
 *   golden/lifa-hour.tsv  每隔 17 天取一天，遍历 13 个代表性小时（含 23 点夜子时）
 */
const fs = require('fs');
const path = require('path');
const { Solar } = require('lunar-javascript');

const OUT_DIR = path.join(__dirname, 'golden');
const STEMS = '甲乙丙丁戊己庚辛壬癸';
const BRANCHES = '子丑寅卯辰巳午未申酉戌亥';

function cycleIndex(gz) {
  const s = STEMS.indexOf(gz[0]);
  const b = BRANCHES.indexOf(gz[1]);
  for (let i = 0; i < 60; i++) if (i % 10 === s && i % 12 === b) return i;
  return -1;
}

function row(y, m, d, h) {
  const lunar = Solar.fromYmdHms(y, m, d, h, 30, 0).getLunar();
  const rawMonth = lunar.getMonth();
  const gz = [
    lunar.getYearInGanZhiExact(),
    lunar.getMonthInGanZhiExact(),
    lunar.getDayInGanZhiExact(),
    lunar.getTimeInGanZhi()
  ].map(cycleIndex);
  const hourBranch = BRANCHES.indexOf(lunar.getTimeZhi());
  // 旬空：以日柱所在旬推
  const dayIdx = gz[2];
  const z = ((Math.floor(dayIdx / 10) * 10) % 12 + 12) % 12;
  const kong = [(z + 10) % 12, (z + 11) % 12];
  return [
    y, m, d, h,
    lunar.getYear(), Math.abs(rawMonth), lunar.getDay(), rawMonth < 0 ? 1 : 0,
    gz[0], gz[1], gz[2], gz[3],
    hourBranch, kong[0], kong[1]
  ].join('\t');
}

const DAY = 86400000;
function main() {
  fs.mkdirSync(OUT_DIR, { recursive: true });

  // 逐日
  const dayLines = [
    '# 公历年 月 日 时 | 农历年 月 日 闰 | 年柱 月柱 日柱 时柱 | 时辰支 旬空1 旬空2'
  ];
  const start = Date.UTC(1900, 1, 1);
  const end = Date.UTC(2100, 11, 31);
  let n = 0;
  for (let t = start; t <= end; t += DAY) {
    const d = new Date(t);
    dayLines.push(row(d.getUTCFullYear(), d.getUTCMonth() + 1, d.getUTCDate(), 12));
    n++;
  }
  fs.writeFileSync(path.join(OUT_DIR, 'lifa-day.tsv'), dayLines.join('\n') + '\n');
  console.log(`逐日基准：${n} 天`);

  // 逐时辰（抽样日期）
  const hourLines = [
    '# 公历年 月 日 时 | 农历年 月 日 闰 | 年柱 月柱 日柱 时柱 | 时辰支 旬空1 旬空2'
  ];
  const hours = [0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 23];
  let m2 = 0, step = 0;
  for (let t = start; t <= end; t += DAY) {
    step++;
    if (step % 17 !== 0) continue;
    const d = new Date(t);
    for (const h of hours) {
      hourLines.push(row(d.getUTCFullYear(), d.getUTCMonth() + 1, d.getUTCDate(), h));
      m2++;
    }
  }
  fs.writeFileSync(path.join(OUT_DIR, 'lifa-hour.tsv'), hourLines.join('\n') + '\n');
  console.log(`逐时辰基准：${m2} 条（${hours.length} 个小时 × 抽样日期）`);
}

main();
