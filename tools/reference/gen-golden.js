/**
 * 生成紫微斗数对照基准数据（基准实现：iztro）
 *
 * 覆盖完整的排盘输入网格：
 *   10 个年干 × 12 个农历月 × 30 个农历日 × 12 时辰 × 2 性别 = 86,400 组
 * 每组都落在真实存在的农历日期上（自动挑选该月有 30 天的年份）。
 *
 * 输出 golden/ziwei-golden.tsv，每行一组：
 *   农历年 月 日 时支序 性别 闰月 | 命宫支 身宫支 五行局 紫微宫 天府宫 | 十四主星宫位 | 四化
 *
 * 说明：完整 astrolabe（含辅星杂曜）较慢，这里直接调用 iztro 的核心函数，
 *       覆盖「命宫 · 身宫 · 五行局 · 紫微 · 天府 · 十四主星宫位 · 四化」。
 */
const fs = require('fs');
const path = require('path');
const os = require('os');
const { Worker, isMainThread, parentPort, workerData } = require('worker_threads');

const OUT_DIR = path.join(__dirname, 'golden');
const OUT_FILE = path.join(OUT_DIR, 'ziwei-golden.tsv');
const YEAR_FROM = 1984;
const YEAR_TO = 2043;

const MAJORS = ['紫微', '天机', '太阳', '武曲', '天同', '廉贞', '天府', '太阴', '贪狼', '巨门', '天相', '天梁', '七杀', '破军'];
const EXTRAS = ['文昌', '文曲', '左辅', '右弼'];
const STAR_INDEX = new Map([...MAJORS, ...EXTRAS].map((n, i) => [n, i]));
const BRANCHES = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];
const CN_NUM = { '二': 2, '三': 3, '四': 4, '五': 5, '六': 6 };
const MUTAGEN_KEY = { '禄': 0, '权': 1, '科': 2, '忌': 3 };
const PALACE_NAMES_ZH = ['命宫', '父母', '福德', '田宅', '官禄', '仆役', '迁移', '疾厄', '财帛', '子女', '夫妻', '兄弟'];
const PALACE_IDX = new Map(PALACE_NAMES_ZH.map((n, i) => [n, i]));
const STEMS_ZH = ['甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸'];
const BRANCHES_ZH = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];
/// 十六颗辅煞星，顺序须与 Swift 端 ZiweiConst.miscStars 一致
const MISC_STARS = ['左辅', '右弼', '文昌', '文曲', '天魁', '天钺', '禄存', '天马',
  '擎羊', '陀罗', '火星', '铃星', '地空', '地劫', '红鸾', '天喜'];

/** 为每个年干、每个农历月挑一个真实存在且天数为 30 的年份 */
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
      if (chosen === null) {
        for (const y of years) {
          const ly = LunarYear.fromYear(y);
          const mm = ly.getMonths().find(x => x.getYear() === y && x.getMonth() === m);
          if (mm) { chosen = y; len = mm.getDayCount(); break; }
        }
      }
      if (chosen === null) throw new Error(`找不到 ${stem} 干 ${m} 月的可用年份`);
      months.push({ month: m, year: chosen, days: Math.min(len, 30) });
    }
    plan.set(stem, months);
  }
  return plan;
}

function buildStem(months) {
  const { Lunar } = require('lunar-javascript');
  const palace = require('iztro/lib/astro/palace');
  const { getStartIndex, getZuoYouIndex, getChangQuIndex, getKuiYueIndex,
    getLuYangTuoMaIndex, getHuoLingIndex, getKongJieIndex, getLuanXiIndex } = require('iztro/lib/star/location');
  const { getMajorStar } = require('iztro/lib/star');
  const { heavenlyStems } = require('iztro/lib/data/heavenlyStems');
  const STEM_KEYS = ['jiaHeavenly', 'yiHeavenly', 'bingHeavenly', 'dingHeavenly', 'wuHeavenly',
    'jiHeavenly', 'gengHeavenly', 'xinHeavenly', 'renHeavenly', 'guiHeavenly'];
  const STAR_KEY_TO_NAME = {
    ziweiMaj: '紫微', tianjiMaj: '天机', taiyangMaj: '太阳', wuquMaj: '武曲', tiantongMaj: '天同',
    lianzhenMaj: '廉贞', tianfuMaj: '天府', taiyinMaj: '太阴', tanlangMaj: '贪狼', jumenMaj: '巨门',
    tianxiangMaj: '天相', tianliangMaj: '天梁', qishaMaj: '七杀', pojunMaj: '破军',
    wenchangMin: '文昌', wenquMin: '文曲', zuofuMin: '左辅', youbiMin: '右弼'
  };

  // 四化只由年干决定，直接读 iztro 自己的天干四化表（禄权科忌四星）
  function sihuaByStem(stemIndex) {
    const list = heavenlyStems[STEM_KEYS[stemIndex]].mutagen;
    return list.map(k => {
      const name = STAR_KEY_TO_NAME[k];
      const idx = STAR_INDEX.get(name);
      if (idx === undefined) throw new Error('未收录的四化星：' + k);
      return idx;
    });
  }

  const rows = [];
  for (const plan of months) {
    for (let day = 1; day <= plan.days; day++) {
      const lunar = Lunar.fromYmd(plan.year, plan.month, day);
      const solarDate = lunar.getSolar().toYmd();
      for (let t = 0; t < 12; t++) {
        const param = { solarDate, timeIndex: t, fixLeap: true };
        const sb = palace.getSoulAndBody(param);
        const feChar = String(palace.getFiveElementsClass(sb.heavenlyStemOfSoul, sb.earthlyBranchOfSoul)).match(/[二三四五六]/u);
        const fe = feChar ? CN_NUM[feChar[0]] : 0;
        const start = getStartIndex(param);
        const starGrid = getMajorStar(param);

        const starPalace = new Array(14).fill(-1);
        starGrid.forEach((stars, palaceIndex) => {
          for (const s of stars) {
            const name = s.name;
            const mi = MAJORS.indexOf(name);
            if (mi >= 0) starPalace[mi] = palaceIndex;
          }
        });
        if (starPalace.some(v => v < 0)) throw new Error(`星阵缺失 ${solarDate} ${t}`);

        const soulB = BRANCHES.indexOf(sb.earthlyBranchOfSoul);
        // getSoulAndBody 只返回 bodyIndex，身宫地支需自行换算（寅宫为 0）
        const bodyB = (sb.bodyIndex + 2) % 12;
        const stemIndex = ((plan.year - 4) % 10 + 10) % 10;
        const branchIndex = ((plan.year - 4) % 12 + 12) % 12;
        const sihua = sihuaByStem(stemIndex);

        // ── 第二层：十二宫排布 ──
        const names = palace.getPalaceNames(sb.soulIndex).map(n => PALACE_IDX.get(n));
        if (names.some(v => v === undefined)) throw new Error('宫名未收录：' + palace.getPalaceNames(sb.soulIndex));
        const emptyFlags = [];
        for (let p = 0; p < 12; p++) emptyFlags.push(starPalace.includes(p) ? '0' : '1');

        // ── 第二层：辅星煞星 ──
        const zy = getZuoYouIndex(plan.month);                       // 左辅右弼按农历月
        const cq = getChangQuIndex(t);                               // 文昌文曲按时辰
        const ky = getKuiYueIndex(STEMS_ZH[stemIndex]);              // 天魁天钺按年干
        const lytm = getLuYangTuoMaIndex(STEMS_ZH[stemIndex], BRANCHES_ZH[branchIndex]);
        const hl = getHuoLingIndex(BRANCHES_ZH[branchIndex], t);     // 火铃按年支 + 时辰
        const kj = getKongJieIndex(t);                               // 空劫按时辰
        const lx = getLuanXiIndex(BRANCHES_ZH[branchIndex]);         // 红鸾天喜按年支
        const misc = [
          zy.zuoIndex, zy.youIndex, cq.changIndex, cq.quIndex,
          ky.kuiIndex, ky.yueIndex, lytm.luIndex, lytm.maIndex,
          lytm.yangIndex, lytm.tuoIndex, hl.huoIndex, hl.lingIndex,
          kj.kongIndex, kj.jieIndex, lx.hongluanIndex, lx.tianxiIndex
        ];
        if (misc.some(v => v === undefined || v < 0 || v > 11)) {
          throw new Error(`辅煞星异常 ${solarDate} ${t}：` + misc.join(','));
        }

        for (const gender of [0, 1]) {
          // 大限：阳男阴女顺行、阴男阳女逆行
          const hz = palace.getHoroscope({
            solarDate, timeIndex: t, gender: gender === 0 ? '男' : '女', fixLeap: true
          });
          const dStart = [], dStem = [], dBranch = [];
          for (let p = 0; p < 12; p++) {
            const d = hz.decadals[p];
            dStart.push(d ? d.range[0] : -1);
            dStem.push(d ? STEMS_ZH.indexOf(d.heavenlyStem) : -1);
            dBranch.push(d ? BRANCHES_ZH.indexOf(d.earthlyBranch) : -1);
          }
          rows.push([
            plan.year, plan.month, day, t, gender, 0,
            soulB, bodyB, fe, start.ziweiIndex, start.tianfuIndex,
            starPalace.map(v => v.toString(16)).join(''),
            sihua.join(','),
            names.join(','), sb.bodyIndex, emptyFlags.join(''),
            dStart.join(','), dStem.join(','), dBranch.join(','), misc.join(',')
          ].join('\t'));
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
  console.log('覆盖：10 年干 × 12 月 × 30 日 × 12 时辰 × 2 性别 = 86,400 组');

  const stream = fs.createWriteStream(OUT_FILE);
  stream.write('# ziwei golden v1 · 基准实现 iztro · 年干×月×日×时×性别 全网格\n');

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
