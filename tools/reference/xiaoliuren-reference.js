/* Qigua reference engine extracted from the project visualization prototype. */

var LX = (function(){
  var LUNAR_INFO = [
    0x04bd8,0x04ae0,0x0a570,0x054d5,0x0d260,0x0d950,0x16554,0x056a0,0x09ad0,0x055d2,
    0x04ae0,0x0a5b6,0x0a4d0,0x0d250,0x1d255,0x0b540,0x0d6a0,0x0ada2,0x095b0,0x14977,
    0x04970,0x0a4b0,0x0b4b5,0x06a50,0x06d40,0x1ab54,0x02b60,0x09570,0x052f2,0x04970,
    0x06566,0x0d4a0,0x0ea50,0x16a95,0x05ad0,0x02b60,0x186e3,0x092e0,0x1c8d7,0x0c950,
    0x0d4a0,0x1d8a6,0x0b550,0x056a0,0x1a5b4,0x025d0,0x092d0,0x0d2b2,0x0a950,0x0b557,
    0x06ca0,0x0b550,0x15355,0x04da0,0x0a5b0,0x14573,0x052b0,0x0a9a8,0x0e950,0x06aa0,
    0x0aea6,0x0ab50,0x04b60,0x0aae4,0x0a570,0x05260,0x0f263,0x0d950,0x05b57,0x056a0,
    0x096d0,0x04dd5,0x04ad0,0x0a4d0,0x0d4d4,0x0d250,0x0d558,0x0b540,0x0b6a0,0x195a6,
    0x095b0,0x049b0,0x0a974,0x0a4b0,0x0b27a,0x06a50,0x06d40,0x0af46,0x0ab60,0x09570,
    0x04af5,0x04970,0x064b0,0x074a3,0x0ea50,0x06b58,0x05ac0,0x0ab60,0x096d5,0x092e0,
    0x0c960,0x0d954,0x0d4a0,0x0da50,0x07552,0x056a0,0x0abb7,0x025d0,0x092d0,0x0cab5,
    0x0a950,0x0b4a0,0x0baa4,0x0ad50,0x055d9,0x04ba0,0x0a5b0,0x15176,0x052b0,0x0a930,
    0x07954,0x06aa0,0x0ad50,0x05b52,0x04b60,0x0a6e6,0x0a4e0,0x0d260,0x0ea65,0x0d530,
    0x05aa0,0x076a3,0x096d0,0x04afb,0x04ad0,0x0a4d0,0x1d0b6,0x0d250,0x0d520,0x0dd45,
    0x0b5a0,0x056d0,0x055b2,0x049b0,0x0a577,0x0a4b0,0x0aa50,0x1b255,0x06d20,0x0ada0,
    0x14b63,0x09370,0x049f8,0x04970,0x064b0,0x168a6,0x0ea50,0x06b20,0x1a6c4,0x0aae0,
    0x092e0,0x0d2e3,0x0c960,0x0d557,0x0d4a0,0x0da50,0x05d55,0x056a0,0x0a6d0,0x055d4,
    0x052d0,0x0a9b8,0x0a950,0x0b4a0,0x0b6a6,0x0ad50,0x055a0,0x0aba4,0x0a5b0,0x052b0,
    0x0b273,0x06930,0x07337,0x06aa0,0x0ad50,0x14b55,0x04b60,0x0a570,0x054e4,0x0d160,
    0x0e968,0x0d520,0x0daa0,0x16aa6,0x056d0,0x04ae0,0x0a9d4,0x0a2d0,0x0d150,0x0f252,
    0x0d520];
  /* 太阳视黄经：VSOP87 截断级数（Meeus《Astronomical Algorithms》第 25 章） */
  var VSOP_L0=[[175347046,0,0],[3341656,4.6692568,6283.07585],[34894,4.6261,12566.1517],[3497,2.7441,5753.3849],[3418,2.8289,3.5231],[3136,3.6277,77713.7715],[2676,4.4181,7860.4194],[2343,6.1352,3930.2097],[1324,0.7425,11506.7698],[1273,2.0371,529.691],[1199,1.1096,1577.3435],[990,5.233,5884.927],[902,2.045,26.298],[857,3.508,398.149],[780,1.179,5223.694],[753,2.533,5507.553],[505,4.583,18849.228],[492,4.205,775.523],[357,2.92,0.067],[317,5.849,11790.629],[284,1.899,796.298],[271,0.315,10977.079],[243,0.345,5486.778],[206,4.806,2544.314],[205,1.869,5573.143],[202,2.458,6069.777],[156,0.833,213.299],[132,3.411,2942.463],[126,1.083,20.775],[115,0.645,0.98],[103,0.636,4694.003],[102,0.976,15720.839],[102,4.267,7.114],[99,6.21,2146.17],[98,0.68,155.42],[86,5.98,161000.69],[85,1.3,6275.96],[85,3.67,71430.7],[80,1.81,17260.15],[79,3.04,12036.46],[75,1.76,5088.63],[74,3.5,3154.69],[74,4.68,801.82],[70,0.83,9437.76],[62,3.98,8827.39],[61,1.82,7084.9],[57,2.78,6286.6],[56,4.39,14143.5],[56,3.47,6279.55],[52,0.19,12139.55],[52,1.33,1748.02],[51,0.28,5856.48],[49,0.49,1194.45],[41,5.37,8429.24],[41,2.4,19651.05],[39,6.17,10447.39],[37,6.04,10213.29],[37,2.57,1059.38],[36,1.71,2352.87],[36,1.78,6812.77],[33,0.59,17789.85],[30,0.44,83996.85],[30,2.74,1349.87],[25,3.16,4690.48]];
  var VSOP_L1=[[628331966747,0,0],[206059,2.678235,6283.07585],[4303,2.6351,12566.1517],[425,1.59,3.523],[119,5.796,26.298],[109,2.966,1577.344],[93,2.59,18849.23],[72,1.14,529.69],[68,1.87,398.15],[67,4.41,5507.55],[59,2.89,5223.69],[56,2.17,155.42],[45,0.4,796.3],[36,0.47,775.52],[29,2.65,7.11],[21,5.34,0.98],[19,1.85,5486.78],[19,4.97,213.3],[17,2.99,6275.96],[16,0.03,2544.31],[16,1.43,2146.17],[15,1.21,10977.08],[12,2.83,1748.02],[12,3.26,5088.63],[12,5.27,1194.45],[12,2.08,4694],[11,0.77,553.57],[10,1.3,6286.6],[10,4.24,1349.87],[9,2.7,242.73],[9,5.64,951.72],[8,5.3,2352.87],[6,2.65,9437.76],[6,4.67,4690.48]];
  var VSOP_L2=[[52919,0,0],[8720,1.0721,6283.0758],[309,0.867,12566.152],[27,0.05,3.52],[16,5.19,26.3],[16,3.68,155.42],[10,0.76,18849.23],[9,2.06,77713.77],[7,0.83,775.52],[5,4.66,1577.34],[4,1.03,7.11],[4,3.44,5573.14],[3,5.14,796.3],[3,6.05,5507.55],[3,1.19,242.73],[3,6.12,529.69],[3,0.31,398.15],[3,2.28,553.57],[2,4.38,5223.69],[2,3.75,0.98]];
  var VSOP_L3=[[289,5.844,6283.076],[35,0,0],[17,5.49,12566.15],[3,5.2,155.42],[1,4.72,3.52],[1,5.3,18849.23],[1,5.97,242.73]];
  var VSOP_L4=[[114,3.142,0],[8,4.13,6283.08],[1,3.84,12566.15]];
  var VSOP_L5=[[1,3.14,0]];
  function vsopSum(t,tau){var s=0;for(var i=0;i<t.length;i++){s+=t[i][0]*Math.cos(t[i][1]+t[i][2]*tau);}return s;}
  function sunLongitude(jd){
    var T=(jd-2451545)/36525, tau=T/10;
    var L=(vsopSum(VSOP_L0,tau)+vsopSum(VSOP_L1,tau)*tau+vsopSum(VSOP_L2,tau)*tau*tau
      +vsopSum(VSOP_L3,tau)*Math.pow(tau,3)+vsopSum(VSOP_L4,tau)*Math.pow(tau,4)
      +vsopSum(VSOP_L5,tau)*Math.pow(tau,5))/1e8;
    var theta=L*180/Math.PI+180;
    var omega=(125.04452-1934.136261*T)*Math.PI/180;
    var lam=theta-0.09033/3600-17.2*Math.sin(omega)/3600-20.4898/3600;
    return ((lam%360)+360)%360;
  }
  var TERM_TARGET={0:285,2:315,4:345,6:15,8:45,10:75,12:105,14:135,16:165,18:195,20:225,22:255};
  var TERM_GUESS={0:[1,6],2:[2,4],4:[3,6],6:[4,5],8:[5,6],10:[6,6],12:[7,7],14:[8,8],16:[9,8],18:[10,8],20:[11,7],22:[12,7]};
  var TERM_CACHE={};
  function solarTerm(year,idx){
    var key=year+'_'+idx;
    if(TERM_CACHE[key]!==undefined)return TERM_CACHE[key];
    var target=TERM_TARGET[idx], g=TERM_GUESS[idx];
    var guess=(Date.UTC(year,g[0]-1,g[1])-Date.UTC(1970,0,1))/86400000+2440587.5;
    var f=function(jd){var d=sunLongitude(jd)-target;while(d>180){d-=360;}while(d<-180){d+=360;}return d;};
    var lo=guess-7, hi=guess+7;
    for(var i=0;i<70;i++){var mid=(lo+hi)/2;if(f(mid)<0){lo=mid;}else{hi=mid;}}
    var ms=((lo+hi)/2-2440587.5)*86400000;
    TERM_CACHE[key]=ms;
    return ms;
  }
  var GAN = '甲乙丙丁戊己庚辛壬癸'.split('');
  var ZHI = '子丑寅卯辰巳午未申酉戌亥'.split('');
  var ZHI_WX = {子:'水',丑:'土',寅:'木',卯:'木',辰:'土',巳:'火',午:'火',未:'土',申:'金',酉:'金',戌:'土',亥:'水'};
  var GUA_WX = {乾:'金',兑:'金',离:'火',震:'木',巽:'木',坎:'水',艮:'土',坤:'土'};
  var SHENG = {木:'火',火:'土',土:'金',金:'水',水:'木'};
  var KE = {木:'土',土:'水',水:'火',火:'金',金:'木'};
  var TRIGRAMS = [
    {name:'乾', lines:[1,1,1]},
    {name:'兑', lines:[1,1,0]},
    {name:'离', lines:[1,0,1]},
    {name:'震', lines:[1,0,0]},
    {name:'巽', lines:[0,1,1]},
    {name:'坎', lines:[0,1,0]},
    {name:'艮', lines:[0,0,1]},
    {name:'坤', lines:[0,0,0]}
  ];
  var GUA_NAMES = [
    ['乾为天','天泽履','天火同人','天雷无妄','天风姤','天水讼','天山遁','天地否'],
    ['泽天夬','兑为泽','泽火革','泽雷随','泽风大过','泽水困','泽山咸','泽地萃'],
    ['火天大有','火泽睽','离为火','火雷噬嗑','火风鼎','火水未济','火山旅','火地晋'],
    ['雷天大壮','雷泽归妹','雷火丰','震为雷','雷风恒','雷水解','雷山小过','雷地豫'],
    ['风天小畜','风泽中孚','风火家人','风雷益','巽为风','风水涣','风山渐','风地观'],
    ['水天需','水泽节','水火既济','水雷屯','水风井','坎为水','水山蹇','水地比'],
    ['山天大畜','山泽损','山火贲','山雷颐','山风蛊','山水蒙','艮为山','山地剥'],
    ['地天泰','地泽临','地火明夷','地雷复','地风升','地水师','地山谦','坤为地']
  ];
  var NAJIA = {
    乾:{inner:['子','寅','辰'],outer:['午','申','戌']},
    坎:{inner:['寅','辰','午'],outer:['申','戌','子']},
    艮:{inner:['辰','午','申'],outer:['戌','子','寅']},
    震:{inner:['子','寅','辰'],outer:['午','申','戌']},
    巽:{inner:['丑','亥','酉'],outer:['未','巳','卯']},
    离:{inner:['卯','丑','亥'],outer:['酉','未','巳']},
    坤:{inner:['未','巳','卯'],outer:['丑','亥','酉']},
    兑:{inner:['巳','卯','丑'],outer:['亥','酉','未']}
  };
  var LIUSHEN = ['青龙','朱雀','勾陈','螣蛇','白虎','玄武'];
  var LIUSHEN_START = {甲乙:0, 丙丁:1, 戊:2, 己:3, 庚辛:4, 壬癸:5};
  var PALACES = [
    {name:'大安',wx:'木',shen:'青龙',dir:'东方',color:'青',nums:'一·五·七',score:2,level:'吉',
     line:'身不动时，五行属木，临青龙。主安稳、守成，宜静不宜动，谋事主一、五、七。'},
    {name:'留连',wx:'水',shen:'玄武',dir:'北方',color:'玄',nums:'二·八·十',score:-1,level:'平',
     line:'卒未归时，五行属水，临玄武。主拖延、纠缠，事多反复，谋事主二、八、十。'},
    {name:'速喜',wx:'火',shen:'朱雀',dir:'南方',color:'赤',nums:'三·六·九',score:3,level:'大吉',
     line:'人便至时，五行属火，临朱雀。主迅速、喜庆，消息在途，谋事主三、六、九。'},
    {name:'赤口',wx:'金',shen:'白虎',dir:'西方',color:'白',nums:'四·七·十',score:-2,level:'凶',
     line:'官事凶时，五行属金，临白虎。主口舌、争执，防是非与意外，谋事主四、七、十。'},
    {name:'小吉',wx:'木',shen:'六合',dir:'东南',color:'黄',nums:'一·五·七',score:2,level:'吉',
     line:'人来喜时，五行属木，临六合。主和合、得助，人情相向，谋事主一、五·七。'},
    {name:'空亡',wx:'土',shen:'勾陈',dir:'中央',color:'黄',nums:'三·六·九',score:-3,level:'大凶',
     line:'音信稀时，五行属土，临勾陈。主落空、虚耗，事多无着，谋事主三、六、九。'}
  ];
  var CATS = [
    {key:'general',name:'综合',ys:'世爻',hint:'以世爻为我，观用神向背。'},
    {key:'wealth',name:'财运',ys:'妻财',hint:'财爻为用，喜生扶、忌空破。'},
    {key:'career',name:'事业',ys:'官鬼',hint:'官鬼为用，喜得地、忌受克。'},
    {key:'love',name:'感情',ys:'妻财',hint:'以财官为用，观生合与冲克。'},
    {key:'health',name:'健康',ys:'官鬼',hint:'官鬼为病，子孙为药。'},
    {key:'travel',name:'出行',ys:'父母',hint:'父母为用，主舟车行程。'},
    {key:'study',name:'学业',ys:'父母',hint:'父母为用，主文书与师傅。'},
    {key:'lost',name:'寻物',ys:'妻财',hint:'以财爻为用，观其所落方位。'}
  ];

  function lYearDays(y){var i,sum=348;for(i=0x8000;i>0x8;i>>=1){sum+=(LUNAR_INFO[y-1900]&i)?1:0;}return sum+leapDays(y);}
  function leapMonth(y){return LUNAR_INFO[y-1900]&0xf;}
  function leapDays(y){if(leapMonth(y)){return (LUNAR_INFO[y-1900]&0x10000)?30:29;}return 0;}
  function monthDays(y,m){return (LUNAR_INFO[y-1900]&(0x10000>>m))?30:29;}

  function solarToLunar(y,m,d){
    var offset = Math.round((Date.UTC(y,m-1,d) - Date.UTC(1900,0,31))/86400000);
    var i, temp=0;
    for(i=1900;i<2101&&offset>0;i++){temp=lYearDays(i);offset-=temp;}
    if(offset<0){offset+=temp;i--;}
    var ly=i, leap=leapMonth(ly), isLeap=false, lm=1;
    for(lm=1;lm<13&&offset>0;lm++){
      if(leap>0&&lm===leap+1&&!isLeap){--lm;isLeap=true;temp=leapDays(ly);}
      else{temp=monthDays(ly,lm);}
      if(isLeap&&lm===leap+1){isLeap=false;}
      offset-=temp;
    }
    if(offset===0&&leap>0&&lm===leap+1){if(isLeap){isLeap=false;}else{isLeap=true;--lm;}}
    if(offset<0){offset+=temp;--lm;}
    return {year:ly,month:lm,day:offset+1,isLeap:isLeap};
  }

  function jdn(y,m,d){
    var a=Math.floor((14-m)/12), yy=y+4800-a, mm=m+12*a-3;
    return d+Math.floor((153*mm+2)/5)+365*yy+Math.floor(yy/4)-Math.floor(yy/100)+Math.floor(yy/400)-32045;
  }
  function dayGanZhi(y,m,d){
    var idx=((jdn(y,m,d)+49)%60+60)%60;
    return {idx:idx, gan:GAN[idx%10], zhi:ZHI[idx%12]};
  }
  function termDay(y,n){return new Date(solarTerm(y,n)+8*3600000).getUTCDate();}
  var TERM_MONTH = [[0,1],[2,2],[4,3],[6,4],[8,5],[10,6],[12,7],[14,8],[16,9],[18,10],[20,11],[22,0]];
  /* 月支以「节」的精确时刻为界（交节那一分钟即换月） */
  function monthZhiOf(msUtc){
    var y=new Date(msUtc+8*3600000).getUTCFullYear();
    var branch=0,best=-Infinity;
    for(var yy=y-1;yy<=y;yy++){
      for(var i=0;i<TERM_MONTH.length;i++){
        var t=solarTerm(yy,TERM_MONTH[i][0]);
        if(t<=msUtc&&t>best){best=t;branch=TERM_MONTH[i][1];}
      }
    }
    return branch;
  }
  function yearGanZhi(lunarYear, afterLichun){
    var y = lunarYear;
    if(!afterLichun){y=y-1;}
    var idx=((y-4)%60+60)%60;
    return {idx:idx,gan:GAN[idx%10],zhi:ZHI[idx%12]};
  }
  function hourBranch(hour){return Math.floor(((hour+1)%24)/2)%12;}
  function hourGan(dayGanIdx,branch){
    var startMap=[0,2,4,6,8];
    var start=startMap[dayGanIdx%5];
    return GAN[(start+branch)%10];
  }
  function xunKong(dayGZIdx){
    var xun=Math.floor(dayGZIdx/10);
    var z=(xun*10)%12;
    return [ZHI[(z+10)%12],ZHI[(z+11)%12]];
  }
  function gz(idx){return GAN[idx%10]+ZHI[idx%12];}

  var PALACE_MAP = (function(){
    var map={};
    TRIGRAMS.forEach(function(tri){
      var base=tri.lines.concat(tri.lines);
      var seq=[[base,6]];
      var cur=base.slice();
      for(var n=1;n<=5;n++){
        cur=cur.slice();
        cur[n-1]=cur[n-1]?0:1;
        seq.push([cur.slice(),n]);
      }
      var you=seq[5][0].slice();
      you[3]=you[3]?0:1;
      seq.push([you.slice(),4]);
      var gui=you.slice();
      gui[0]=base[0];gui[1]=base[1];gui[2]=base[2];
      seq.push([gui.slice(),3]);
      seq.forEach(function(item){
        map[item[0].join('')]={palace:tri.name,shi:item[1]};
      });
    });
    return map;
  })();

  function trigramIndexByLines(lines){
    var key=lines.join('');
    for(var i=0;i<8;i++){if(TRIGRAMS[i].lines.join('')===key){return i;}}
    return 0;
  }
  function guaFromTrigrams(upperIdx,lowerIdx){
    var lines = TRIGRAMS[lowerIdx].lines.concat(TRIGRAMS[upperIdx].lines);
    return {lines:lines,upper:upperIdx,lower:lowerIdx,name:GUA_NAMES[upperIdx][lowerIdx]};
  }
  function rel(yongWx,tiWx){
    if(yongWx===tiWx){return {key:'bihe',text:'体用比和，同气相求，谋为顺遂。',level:'吉',score:2};}
    if(SHENG[yongWx]===tiWx){return {key:'yongshengti',text:'用生体，外力相扶，事有所成。',level:'吉',score:3};}
    if(SHENG[tiWx]===yongWx){return {key:'tishengyong',text:'体生用，耗己之气，付出多于所得。',level:'平',score:-1};}
    if(KE[tiWx]===yongWx){return {key:'tikeyong',text:'体克用，事在掌握，然须费力。',level:'小吉',score:1};}
    return {key:'yongketi',text:'用克体，外力相逼，事多阻碍。',level:'凶',score:-3};
  }

  function computeMeihua(upperIdx,lowerIdx,movingLine){
    var ben=guaFromTrigrams(upperIdx,lowerIdx);
    var huLower=trigramIndexByLines([ben.lines[1],ben.lines[2],ben.lines[3]]);
    var huUpper=trigramIndexByLines([ben.lines[2],ben.lines[3],ben.lines[4]]);
    var hu=guaFromTrigrams(huUpper,huLower);
    var bl=ben.lines.slice();
    bl[movingLine-1]=bl[movingLine-1]?0:1;
    var bian=guaFromTrigrams(trigramIndexByLines([bl[3],bl[4],bl[5]]),trigramIndexByLines([bl[0],bl[1],bl[2]]));
    bian.lines=bl;
    var tiIdx, yongIdx;
    if(movingLine<=3){yongIdx=lowerIdx;tiIdx=upperIdx;}else{yongIdx=upperIdx;tiIdx=lowerIdx;}
    var ti=TRIGRAMS[tiIdx].name, yong=TRIGRAMS[yongIdx].name;
    return {ben:ben,hu:hu,bian:bian,movingLine:movingLine,ti:ti,yong:yong,tiWx:GUA_WX[ti],yongWx:GUA_WX[yong],relation:rel(GUA_WX[yong],GUA_WX[ti])};
  }

  function liuqin(gongWx,yaoWx){
    if(gongWx===yaoWx)return '兄弟';
    if(SHENG[gongWx]===yaoWx)return '子孙';
    if(KE[gongWx]===yaoWx)return '妻财';
    if(KE[yaoWx]===gongWx)return '官鬼';
    return '父母';
  }
  function zhuangGua(gua,dayGanIdx,kong,movingLine,gongOverride){
    var info=PALACE_MAP[gua.lines.join('')];
    var palaceName=gongOverride||info.palace;
    var gongWx=GUA_WX[palaceName];
    var lowerName=TRIGRAMS[trigramIndexByLines([gua.lines[0],gua.lines[1],gua.lines[2]])].name;
    var upperName=TRIGRAMS[trigramIndexByLines([gua.lines[3],gua.lines[4],gua.lines[5]])].name;
    var zhis=NAJIA[lowerName].inner.concat(NAJIA[upperName].outer);
    var shenStart=null;
    var gan=GAN[dayGanIdx%10];
    if(gan==='甲'||gan==='乙')shenStart=0;
    else if(gan==='丙'||gan==='丁')shenStart=1;
    else if(gan==='戊')shenStart=2;
    else if(gan==='己')shenStart=3;
    else if(gan==='庚'||gan==='辛')shenStart=4;
    else shenStart=5;
    var shi=info.shi, ying=((shi+2)%6)+1;
    var rows=[];
    for(var i=0;i<6;i++){
      var z=zhis[i], wx=ZHI_WX[z];
      rows.push({
        pos:i+1,
        zhi:z, wx:wx,
        liuqin:liuqin(gongWx,wx),
        shen:LIUSHEN[(shenStart+i)%6],
        shiying:(i+1===shi?'世':(i+1===ying?'应':'')),
        kong:kong.indexOf(z)>=0,
        dong:(i+1===movingLine),
        yang:gua.lines[i]===1
      });
    }
    return {palace:palaceName,gongWx:gongWx,shi:shi,ying:ying,rows:rows};
  }

  function chineseMonth(m){return ['正','二','三','四','五','六','七','八','九','十','冬','腊'][m-1]+'月';}
  function chineseDay(d){
    var n1=['','一','二','三','四','五','六','七','八','九','十'];
    if(d<=10)return '初'+n1[d];
    if(d<20)return '十'+n1[d-10];
    if(d===20)return '二十';
    if(d<30)return '廿'+n1[d-20];
    return '三十';
  }

  function reading(date,categoryKey){
    var y=date.getFullYear(), mo=date.getMonth()+1, d=date.getDate(), h=date.getHours();
    var shiftDay = h>=23;
    var dayDate = shiftDay ? new Date(y,mo-1,d+1) : new Date(y,mo-1,d);
    // 农历日期是日历日，23 点后不换日；日柱才按次日算
    var lunar = solarToLunar(y,mo,d);
    var lunarForYear = lunar;
    var msUtc = date.getTime();
    var afterLichun = msUtc >= solarTerm(y,2);
    var ygz = yearGanZhi(y, afterLichun);
    var dgz = dayGanZhi(dayDate.getFullYear(),dayDate.getMonth()+1,dayDate.getDate());
    var mzhi = monthZhiOf(msUtc);
    var mgzIdx = (function(){
      var startMap={甲:2,己:2,乙:4,庚:4,丙:6,辛:6,丁:8,壬:8,戊:0,癸:0};
      var monthOrd=((mzhi-2)+12)%12;
      return (startMap[ygz.gan]+monthOrd)%10;
    })();
    var mgzGan = GAN[mgzIdx%10];
    var hb = hourBranch(h);
    var hg = hourGan(dgz.idx%10,hb);
    var kong = xunKong(dgz.idx);

    var monthPalace = (lunarForYear.month-1+ (lunarForYear.isLeap?0:0))%6;
    var lm = lunar.month;
    var mIdx = (lm-1)%6;
    var dIdx = (mIdx+lunar.day-1)%6;
    var hIdx = (dIdx+hb)%6;

    var yearZhiOrd = ZHI.indexOf(ygz.zhi)+1;
    var sum = yearZhiOrd + lm + lunar.day;
    var upperNum = sum%8||8;
    var lowerNum = (sum+ (hb+1))%8||8;
    var moving = (sum+(hb+1))%6||6;
    var meihua = computeMeihua(upperNum-1,lowerNum-1,moving);
    var benZhuang = zhuangGua(meihua.ben,dgz.idx,kong,moving);
    var bianZhuang = zhuangGua(meihua.bian,dgz.idx,kong,moving,benZhuang.palace);
    var cat = CATS.filter(function(c){return c.key===categoryKey;})[0]||CATS[0];

    var hourPalace = PALACES[hIdx];
    var dayPalace = PALACES[dIdx];
    var monthPalaceObj = PALACES[mIdx];
    var ysRows = benZhuang.rows.filter(function(r){return r.liuqin===cat.ys;});
    if(!ysRows.length && cat.key!=='general'){
      ysRows = benZhuang.rows.filter(function(r){return r.shiying==='世';});
    }
    var ysRow = ysRows[0]||benZhuang.rows[benZhuang.shi-1];

    var score = hourPalace.score*1.0 + dayPalace.score*0.35 + monthPalaceObj.score*0.2 + meihua.relation.score*0.6;
    if(ysRow.kong){score-=1.2;}
    if(ysRow.shen==='青龙'){score+=0.8;}
    if(ysRow.shen==='白虎'||ysRow.shen==='螣蛇'){score-=0.8;}
    var level, levelWord, verdictColor;
    if(score>=3.2){level='吉';levelWord='大吉';verdictColor='var(--lx-good)';}
    else if(score>=1.4){level='吉';levelWord='吉';verdictColor='var(--lx-good)';}
    else if(score>=-0.8){level='平';levelWord='平';verdictColor='var(--lx-mid)';}
    else if(score>=-3){level='凶';levelWord='凶';verdictColor='var(--lx-bad)';}
    else {level='凶';levelWord='大凶';verdictColor='var(--lx-bad)';}

    return {
      date:date, shiftDay:shiftDay, lunar:lunar, lunarName:chineseMonth(lm)+chineseDay(lunar.day)+(lunar.isLeap?'(闰)':''),
      ganzhi:{year:gz(ygz.idx),month:mgzGan+ZHI[mzhi],day:gz(dgz.idx),hour:hg+ZHI[hb]},
      hb:hb, kong:kong, cat:cat,
      mIdx:mIdx,dIdx:dIdx,hIdx:hIdx,
      monthPalace:monthPalaceObj,dayPalace:dayPalace,hourPalace:hourPalace,
      meihua:meihua, benZhuang:benZhuang, bianZhuang:bianZhuang, ysRow:ysRow,
      score:score, level:level, verdict:levelWord, verdictColor:verdictColor,
      steps:(lm-1)+(lunar.day-1)+hb
    };
  }

  /* ---- 三法合断：势 / 变 / 细 分层裁决 ---- */
  function lv(l){
    if(l==='大吉'||l==='吉'||l==='小吉')return '吉';
    if(l==='凶'||l==='大凶')return '凶';
    return '平';
  }
  var FUSE = {
    '吉|吉|吉':['大吉','势头正旺，条件也齐，这件事可以推进。'],
    '吉|吉|平':['吉','方向对、条件基本够，按部就班就能成。'],
    '吉|吉|凶':['吉','方向是对的，但眼下的条件还没到位，先别急着定局。'],
    '吉|平|吉':['吉','大体顺遂，中间会有一两次反复，稳着走能到。'],
    '吉|平|平':['吉','顺中有小波折，属于正常范围，不必多虑。'],
    '吉|平|凶':['平','开头顺，越往后越费劲，宜早留退路。'],
    '吉|凶|吉':['平','事情本身不错，但照现在的做法容易中途出岔子。'],
    '吉|凶|平':['平','方向没问题，过程容易起争执或有反复，换个做法再上。'],
    '吉|凶|凶':['平','看着顺，实际容易翻车，务必留后手、别加码。'],
    '平|吉|吉':['吉','这件事急不来，借人的力、等时机成熟再动，反而成得快。'],
    '平|吉|平':['平','不急不坏，把时间拉长，慢慢推。'],
    '平|吉|凶':['平','有人愿意帮，但条件未齐，先铺路，别急着要结果。'],
    '平|平|吉':['平','不温不火，按规矩办、照流程走，能成。'],
    '平|平|平':['平','没有明显吉凶，是时机未到，等着比动着好。'],
    '平|平|凶':['平','停在原地，条件不足，硬推没有好处。'],
    '平|凶|吉':['平','会碰到阻力，但手上的本钱还在，扛得过去。'],
    '平|凶|平':['平','有阻力，宜缓图，不宜硬碰。'],
    '平|凶|凶':['凶','内外都不配合，此刻不宜强求。'],
    '凶|吉|吉':['吉','局面虽不利，但外力和条件都在，换个方法反而解得开。'],
    '凶|吉|平':['平','凶中有救，但要靠人、靠时机，不宜独断专行。'],
    '凶|吉|凶':['凶','虽有转机，条件不配合，宜止不宜进。'],
    '凶|平|吉':['平','眼下不顺，但自身底子还在，稳住就能过。'],
    '凶|平|平':['凶','不声不响地往下走，宜收缩、宜守成。'],
    '凶|平|凶':['凶','局面对你不利，条件也不够，先停。'],
    '凶|凶|吉':['凶','方向不对、做法也不对，唯手里还有点本钱，先改法。'],
    '凶|凶|平':['凶','这条路眼下不通，停下来调整，别无谓消耗。'],
    '凶|凶|凶':['大凶','三法皆不利，这件事此刻不要再推，止步为上。']
  };
  var ADVICE = {
    '大吉':['趁热打铁，今天就把最关键的那一步落实。','把口头上的约定变成实际动作（转账、签字、见面）。','别在这时候犹豫，机会窗口不长。'],
    '吉':['按计划推进，不必反复权衡。','把该问的人问清楚，把该做的准备做足。','留意应期，回音来了要接得住。'],
    '平':['先看清再动，先把条件补齐，不要靠赌。','催没有用，留一手、留退路。','这件事可以放一放，先做别的，让它自己浮出答案。'],
    '凶':['先停手，把损失控制住，不要再投入新的钱和精力。','换个方向，或者换个人来办。','把话讲明白、把账目留痕，避免口舌。'],
    '大凶':['果断放下，不要再追。','把时间与钱挪到别的选项上。','此时不动，就是最好的动作。']
  };
  var DISCLAIMER = '以上内容依传统术数规则推演并由语言模型润色，仅供文化参考与自我梳理，不构成医疗、投资、法律、婚姻等任何专业建议。涉及健康、财务、法律等重大决定，请咨询相应专业人士。';

  function nextZhiDay(from,zhiList){
    for(var i=1;i<=15;i++){
      var nd=new Date(from.getFullYear(),from.getMonth(),from.getDate()+i);
      var g=dayGanZhi(nd.getFullYear(),nd.getMonth()+1,nd.getDate());
      var z=ZHI[g.idx%12];
      if(zhiList.indexOf(z)>=0){return {date:nd,zhi:z,days:i};}
    }
    return null;
  }
  function fuse(R){
    var shi=lv(R.hourPalace.level);
    var bian=lv(R.meihua.relation.level);
    var xi=R.ysRow.kong?'凶':(R.ysRow.shen==='青龙'?'吉':((R.ysRow.shen==='白虎'||R.ysRow.shen==='螣蛇')?'凶':'平'));
    var row=FUSE[shi+'|'+bian+'|'+xi]||['平','时机不明，宜静观其变。'];
    var verdict=row[0],headline=row[1];

    var reasons={
      shi:'时宫落'+R.hourPalace.name+'（'+R.hourPalace.level+'），五行属'+R.hourPalace.wx+'。',
      bian:'本卦'+R.meihua.ben.name+'，体'+R.meihua.ti+'用'+R.meihua.yong+'，'+R.meihua.relation.text,
      xi:'用神'+R.cat.ys+'在'+R.ysRow.pos+'爻'+R.ysRow.zhi+'（'+R.ysRow.wx+'），'+(R.ysRow.kong?'逢旬空，力量没有落实':'临'+R.ysRow.shen+'，力量有根')
    };

    var conflict;
    var allSame=(shi===bian&&bian===xi);
    if(allSame){
      conflict='三个方法看到的是同一个方向，说明这件事的里外一致，不必再犹豫。';
    }else{
      conflict='三个方法看似不一致，是因为它们看的不是同一层：小六壬看「势」，是这件事的大方向；梅花看「变」，是过程会怎么走；纳甲看「细」，是眼下条件够不够。'
        +'所以「势吉而变凶」不是自相矛盾，是说方向对、但做法有问题；「势凶而细吉」是说局面不利、但你手上的本钱还在。'
        +'本断以「势」为主，用「变」和「细」来修正，不取平均——三法同向时才下重话。';
    }

    var tips=ADVICE[verdict]||ADVICE['平'];
    var extra={wealth:'钱的事宜先算清账，再谈进项。',career:'事业上的事，重点是关系与时序，不是能力。',love:'感情上的事，看对方有没有实际动作，别只听说法。',health:'身体的信号别靠卦，尽快去做正规检查。',travel:'出行的事，把证件、时间、联系人确认两遍再出发。',study:'学业文书靠积累，临场前把该交的东西交齐。',lost:'丢的东西先想最后放的位置，再问人。',general:'先明确自己真正要的是什么，再决定动还是等。'}[R.cat.key];

    var timing;
    if(R.ysRow.kong){
      var nk=nextZhiDay(R.date,R.kong);
      timing='用神正逢旬空（'+R.kong.join('、')+'），现在推也推不动。'+(nk?('最近的填实之日是 '+(nk.date.getMonth()+1)+'月'+nk.date.getDate()+'日（'+nk.zhi+'日），约 '+nk.days+' 天后')+'——到那时再谈、再推，事半功倍。':'出空之后再看动静。');
    }else if(shi==='吉'){
      timing='小六壬应数'+R.hourPalace.nums+'，多半在数日内见分晓，留意接下来几天的消息与回音。';
    }else if(shi==='凶'){
      timing='眼下不宜设期限，先把损失控制住；等这波势头过去，再议下一步。';
    }else{
      timing='不急不缓，大约半月到一月之间会有个说法，不必天天盯着。';
    }

    var timingShort;
    if(R.ysRow.kong){var nk2=nextZhiDay(R.date,R.kong);timingShort=nk2?('出空后 · '+(nk2.date.getMonth()+1)+'月'+nk2.date.getDate()+'日'):'待出空';}
    else if(shi==='吉'){timingShort='数日内 · 应数'+R.hourPalace.nums;}
    else if(shi==='凶'){timingShort='不宜设期限';}
    else{timingShort='半月到一月';}
    return {shi:shi,bian:bian,xi:xi,verdict:verdict,headline:headline,reasons:reasons,conflict:conflict,tips:tips,tip:extra,timing:timing,timingShort:timingShort,disclaimer:DISCLAIMER};
  }

  return {
    reading:reading,fuse:fuse,lv:lv,
    PALACES:PALACES,CATS:CATS,ZHI:ZHI,GAN:GAN,TRIGRAMS:TRIGRAMS,
    solarToLunar:solarToLunar,jdn:jdn,dayGanZhi:dayGanZhi,
    computeMeihua:computeMeihua,guaFromTrigrams:guaFromTrigrams,PALACE_MAP:PALACE_MAP,
    _internals:{
      lYearDays:lYearDays,leapMonth:leapMonth,leapDays:leapDays,monthDays:monthDays,
      solarToLunar:solarToLunar,termDay:termDay,monthZhiOf:monthZhiOf,solarTerm:solarTerm,sunLongitude:sunLongitude,
      hourBranch:hourBranch,hourGan:hourGan,xunKong:xunKong,jdn:jdn,dayGanZhi:dayGanZhi,
      NAJIA:NAJIA,GUA_NAMES:GUA_NAMES,TRIGRAMS:TRIGRAMS,ZHI:ZHI,GAN:GAN,PALACE_MAP:PALACE_MAP,
      zhuangGua:zhuangGua,liuqin:liuqin,rel:rel,SHENG:SHENG,KE:KE,ZHI_WX:ZHI_WX,GUA_WX:GUA_WX,
      LIUSHEN:LIUSHEN,trigramIndexByLines:trigramIndexByLines
    }
  };
})();

module.exports = LX;
