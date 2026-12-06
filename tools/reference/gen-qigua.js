/**
 * 生成起卦三法的对照基准（基准实现：同目录打包的 JS 引擎）
 *
 * 两份输出：
 *   golden/qigua-gua.tsv    年支 × 农历月 × 农历日 × 时辰 = 51,840 组
 *       小六壬三宫（用掌诀逐位推数，独立于闭式公式）
 *       梅花本卦 / 互卦 / 变卦 / 动爻 / 体用
 *   golden/qigua-najia.tsv  本卦 64 × 动爻 6 × 日干 10 × 旬 6 = 23,040 组
 *       京房八宫装卦：宫、世应、六爻的六神 / 六亲 / 地支 / 阴阳 / 空 / 动
 *
 * `xiaoliuren-reference.js` 是从早期可视化原型中机械提取的对照实现，
 * 只用于生成 golden 数据，不进入 App 产物。
 */
const fs = require('fs');
const path = require('path');

const LX = require(path.join(__dirname, 'xiaoliuren-reference.js'));

const REL_CODE = { yongshengti: 0, bihe: 1, tishengyong: 2, tikeyong: 3, yongketi: 4 };
const LIUQIN_CODE = { 兄弟: 0, 子孙: 1, 妻财: 2, 官鬼: 3, 父母: 4 };
const WUXING_CODE = { 金: 0, 木: 1, 水: 2, 火: 3, 土: 4 };

/** 掌诀逐位推数（直译，不依赖闭式公式） */
function palm(month, day, hourBranch, n = 9) {
  let p = 0, i = 1;
  while (i < month) { p = (p + 1) % n; i++; }
  const m = p;
  i = 1;
  while (i < day) { p = (p + 1) % n; i++; }
  const d = p;
  i = 0;
  while (i < hourBranch) { p = (p + 1) % n; i++; }
  return [m, d, p];
}

function main() {
  const outDir = path.join(__dirname, 'golden');
  fs.mkdirSync(outDir, { recursive: true });

  // ── 梅花 + 小六壬 ──
  const guaLines = ['# 年支 月 日 时 | 本卦上 下 动爻 | 体 用 关系码 | 互卦上 下 | 变卦上 下'];
  for (let yb = 0; yb < 12; yb++) {
    for (let m = 1; m <= 12; m++) {
      for (let d = 1; d <= 30; d++) {
        for (let h = 0; h < 12; h++) {
          const sum = (yb + 1) + m + d;
          const up = sum % 8 === 0 ? 8 : sum % 8;
          const lowTotal = sum + (h + 1);
          const lo = lowTotal % 8 === 0 ? 8 : lowTotal % 8;
          const mv = lowTotal % 6 === 0 ? 6 : lowTotal % 6;
          const r = LX.computeMeihua(up - 1, lo - 1, mv);
          guaLines.push([
            yb, m, d, h,
            r.ben.upper, r.ben.lower, r.movingLine,
            LX.TRIGRAMS.findIndex(t => t.name === r.ti),
            LX.TRIGRAMS.findIndex(t => t.name === r.yong),
            REL_CODE[r.relation.key],
            r.hu.upper, r.hu.lower,
            r.bian.upper, r.bian.lower
          ].join('\t'));
        }
      }
    }
  }
  fs.writeFileSync(path.join(outDir, 'qigua-gua.tsv'), guaLines.join('\n') + '\n');
  console.log(`起卦基准：${guaLines.length - 1} 组`);

  // ── 小六壬：九宫与六宫两套规则 ──
  const xlrLines = ['# 规则(0=九宫 1=六宫) 月 日 时 | 月宫 日宫 时宫'];
  for (const [rule, n] of [[0, 9], [1, 6]]) {
    for (let m = 1; m <= 12; m++) {
      for (let d = 1; d <= 30; d++) {
        for (let h = 0; h < 12; h++) {
          const [a, b, c] = palm(m, d, h, n);
          xlrLines.push([rule, m, d, h, a, b, c].join('\t'));
        }
      }
    }
  }
  fs.writeFileSync(path.join(outDir, 'qigua-xlr.tsv'), xlrLines.join('\n') + '\n');
  console.log(`小六壬基准：${xlrLines.length - 1} 组（九宫 + 六宫）`);

  // ── 纳甲装卦 ──
  const najiaLines = ['# 上卦 下卦 动爻 日干 旬 | 宫 宫五行 世 应 | 六爻：六神 六亲 地支 阴阳 世应 空 动 | 变卦世 应'];
  const zhuang = LX._internals.zhuangGua;
  for (let up = 0; up < 8; up++) {
    for (let lo = 0; lo < 8; lo++) {
      const gua = LX.guaFromTrigrams(up, lo);
      for (let mv = 1; mv <= 6; mv++) {
        const bian = LX.computeMeihua(up, lo, mv).bian;
        for (let stem = 0; stem < 10; stem++) {
          for (let xun = 0; xun < 6; xun++) {
            const z = (xun * 10) % 12;
            // 注意：JS 的 zhuangGua 收的是地支「字」，不是序号
            const kong = [LX.ZHI[(z + 10) % 12], LX.ZHI[(z + 11) % 12]];
            const a = zhuang(gua, stem, kong, mv);
            const b = zhuang(bian, stem, kong, mv, a.palace);
            const col = f => a.rows.map(r => f(r)).join(',');
            najiaLines.push([
              up, lo, mv, stem, xun,
              LX.TRIGRAMS.findIndex(t => t.name === a.palace),
              WUXING_CODE[a.gongWx],
              a.shi, a.ying,
              col(r => LX._internals.LIUSHEN.indexOf(r.shen)),
              col(r => LIUQIN_CODE[r.liuqin]),
              col(r => LX.ZHI.indexOf(r.zhi)),
              col(r => r.yang ? 1 : 0),
              col(r => r.shiying === '世' ? 1 : (r.shiying === '应' ? 2 : 0)),
              col(r => r.kong ? 1 : 0),
              col(r => r.dong ? 1 : 0),
              b.shi, b.ying,
              LX.ZHI.indexOf(b.rows[mv - 1].zhi), LIUQIN_CODE[b.rows[mv - 1].liuqin]
            ].join('\t'));
          }
        }
      }
    }
  }
  fs.writeFileSync(path.join(outDir, 'qigua-najia.tsv'), najiaLines.join('\n') + '\n');
  console.log(`纳甲基准：${najiaLines.length - 1} 组`);
}

main();
