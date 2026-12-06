/**
 * 生成紫微「流年层」对照基准数据（基准实现：iztro）
 *
 * 与 gen-golden.js 的区别：那份是**本命盘**静态字段，这份是**随年份变动**的字段 ——
 * 大限宫、流年命宫、流年四化、虚岁。App 里「结合命盘走到的年限」用的就是这一层。
 *
 * 覆盖网格：
 *   10 年干 × 12 农历月 × 3 农历日（初一 / 十五 / 三十）× 12 时辰 × 2 性别 = 8,640 组本命盘
 *   每组本命盘再取 4 个目标年份（生年 +12 / +23 / +34 / +45），共 34,560 次流年查询
 *
 * 关于「日」只取三天：大限宫与流年宫只由「五行局 + 年支阴阳 + 男女」决定，
 * 而五行局由命宫干支定，命宫只依赖生月与生时 —— 生日不影响这一层。
 * 取初一/十五/三十是为了确认这个不敏感，而不是漏测。
 *
 * 输出 golden/ziwei-annual.tsv，每行一组：
 *   农历年 月 日 时支序 性别 闰月 | 目标年 | 大限宫 | 流年命宫 | 流年四化（禄权科忌四星索引，逗号分隔）
 */
const fs = require('fs');
const path = require('path');
const os = require('os');
const { Worker, isMainThread, parentPort, workerData } = require('worker_threads');

const OUT_DIR = path.join(__dirname, 'golden');
const OUT_FILE = path.join(OUT_DIR, 'ziwei-annual.tsv');
const YEAR_FROM = 1984;
const YEAR_TO = 2043;

const ALL_STARS = ['紫微', '天机', '太阳', '武曲', '天同', '廉贞', '天府',
  '太阴', '贪狼', '巨门', '天相', '天梁', '七杀', '破军',
  '文昌', '文曲', '左辅', '右弼'];
const STAR_INDEX = new Map(ALL_STARS.map((n, i) => [n, i]));
const BRANCHES_ZH = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];
const STEMS_ZH = ['甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸'];

const DAYS = [1, 15, 30];
/// 相对生年的目标年份偏移，取任意 4 年，覆盖不同年干年支
const YEAR_OFFSETS = [12, 23, 34, 45];

function pickYears() {
  const { LunarYear } = require('lunar-javascript');
  const byStem = new Map();
  for (let y = YEAR_FROM; y <= YEAR_TO; y++) {
    const stem = ((y - 4) % 10 + 10) % 10;
    if (!byStem.has(stem)) byStem.set(stem, []);
    byStem.get(stem).push(y);
  }
  const plan = new Map();
  for (const [stem, years] of byStem) {
    const months = [];
    for (let m = 1; m <= 12; m++) {
      let chosen = null, len = 0;
      for (const y of years) {
        const ly = LunarYear.fromYear(y);
        const mm = ly.getMonths().find(x => x.getYear() === y && x.getMonth() === m);
        if (mm && mm.getDayCount() >= 30) { chosen = y; len = mm.getDayCount(); break; }
      }
      if (chosen === null) throw new Error(`找不到 ${stem} 干 ${m} 月的可用年份`);
      months.push({ month: m, year: chosen, days: Math.min(len, 30) });
    }
    plan.set(stem, months);
  }
  return plan;
}

function buildStem(months) {
  const { astro } = require('iztro');
  const rows = [];

  for (const plan of months) {
    for (const day of DAYS) {
      for (let t = 0; t < 12; t++) {
        for (const gender of [0, 1]) {
          const a = astro.byLunar(
            `${plan.year}-${plan.month}-${day}`, t,
            gender === 0 ? '男' : '女', false, true);

          for (const offset of YEAR_OFFSETS) {
            const targetYear = plan.year + offset;
            const hz = a.horoscope(`${targetYear}-06-15`);
            const daily = hz.yearly;
            const mutagen = daily.mutagen.map(name => {
              const idx = STAR_INDEX.get(name);
              if (idx === undefined) throw new Error('未收录的四化星：' + name);
              return idx;
            });
            rows.push([
              plan.year, plan.month, day, t, gender, 0,
              targetYear,
              hz.decadal.index,
              daily.index,
              mutagen.join(',')
            ].join('\t'));
          }
        }
      }
    }
  }
  return rows;
}

if (isMainThread) {
  fs.mkdirSync(OUT_DIR, { recursive: true });
  const plan = pickYears();
  const tasks = [...plan.entries()].map(([stem, months]) => ({ stem, months }));
  const workers = Math.max(1, Math.min(os.cpus().length - 1, 8));
  console.log(`年干任务 ${tasks.length} 个，并行 ${workers} 路`);
  console.log('覆盖：10 年干 × 12 月 × 3 日 × 12 时辰 × 2 性别 × 4 目标年 = 34,560 组');

  const stream = fs.createWriteStream(OUT_FILE);
  stream.write('# ziwei annual golden v1 · 基准实现 iztro · 大限宫 / 流年命宫 / 流年四化\n');

  const t0 = Date.now();
  let next = 0, running = 0, done = 0, totalRows = 0, writing = 0;
  const buffered = new Map();

  function launch() {
    while (running < workers && next < tasks.length) {
      const task = tasks[next];
      const index = next;
      next++; running++;
      const w = new Worker(__filename, { workerData: task });
      w.on('message', rows => {
        running--; done++;
        buffered.set(index, rows);
        while (buffered.has(writing)) {
          const rs = buffered.get(writing);
          totalRows += rs.length;
          stream.write(rs.join('\n') + '\n');
          buffered.delete(writing);
          writing++;
        }
        console.log(`  年干 ${task.stem} 完成 · ${rows.length} 组 · 进度 ${done}/${tasks.length} · ${((Date.now() - t0) / 1000).toFixed(0)}s`);
        if (done === tasks.length) {
          stream.end(() => {
            const size = fs.statSync(OUT_FILE).size;
            console.log(`\n完成：${totalRows} 组 · ${(size / 1048576).toFixed(1)} MB · 用时 ${((Date.now() - t0) / 1000).toFixed(0)}s`);
            console.log(`输出：${OUT_FILE}`);
          });
        } else launch();
      });
      w.on('error', e => { console.error('worker error:', e.message); process.exit(1); });
    }
  }
  launch();
} else {
  parentPort.postMessage(buildStem(workerData.months));
}
