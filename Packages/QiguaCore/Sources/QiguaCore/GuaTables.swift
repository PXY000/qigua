import Foundation

/// 八卦与六十四卦的固定表。
///
/// 先天八卦数（乾一兑二离三震四巽五坎六艮七坤八）与数组下标一致：下标 = 先天数 − 1。
public enum GuaTables {

    /// 八卦。lines 自下而上：初爻在前
    public static let trigrams: [(name: String, lines: [Int])] = [
        ("乾", [1, 1, 1]), ("兑", [1, 1, 0]), ("离", [1, 0, 1]), ("震", [1, 0, 0]),
        ("巽", [0, 1, 1]), ("坎", [0, 1, 0]), ("艮", [0, 0, 1]), ("坤", [0, 0, 0])
    ]

    /// 六十四卦名。[上卦][下卦]
    public static let names: [[String]] = [
        ["乾为天", "天泽履", "天火同人", "天雷无妄", "天风姤", "天水讼", "天山遁", "天地否"],
        ["泽天夬", "兑为泽", "泽火革", "泽雷随", "泽风大过", "泽水困", "泽山咸", "泽地萃"],
        ["火天大有", "火泽睽", "离为火", "火雷噬嗑", "火风鼎", "火水未济", "火山旅", "火地晋"],
        ["雷天大壮", "雷泽归妹", "雷火丰", "震为雷", "雷风恒", "雷水解", "雷山小过", "雷地豫"],
        ["风天小畜", "风泽中孚", "风火家人", "风雷益", "巽为风", "风水涣", "风山渐", "风地观"],
        ["水天需", "水泽节", "水火既济", "水雷屯", "水风井", "坎为水", "水山蹇", "水地比"],
        ["山天大畜", "山泽损", "山火贲", "山雷颐", "山风蛊", "山水蒙", "艮为山", "山地剥"],
        ["地天泰", "地泽临", "地火明夷", "地雷复", "地风升", "地水师", "地山谦", "坤为地"]
    ]

    /// 八卦五行
    public static let guaWuXing: [String: String] = [
        "乾": "金", "兑": "金", "离": "火", "震": "木",
        "巽": "木", "坎": "水", "艮": "土", "坤": "土"
    ]

    /// 地支五行（下标 0=子 … 11=亥）
    public static let branchWuXing = ["水", "土", "木", "木", "土", "火", "火", "土", "金", "金", "土", "水"]

    /// 五行相生、相克
    public static let sheng: [String: String] = ["木": "火", "火": "土", "土": "金", "金": "水", "水": "木"]
    public static let ke: [String: String] = ["木": "土", "土": "水", "水": "火", "火": "金", "金": "木"]

    /// 六神（自初爻起，次序固定）
    public static let liuShen = ["青龙", "朱雀", "勾陈", "螣蛇", "白虎", "玄武"]

    /// 八卦纳甲：内卦（下卦）三爻、外卦（上卦）三爻，皆自初爻起
    public static let naJia: [String: (inner: [Int], outer: [Int])] = [
        "乾": ([0, 2, 4], [6, 8, 10]),      // 子寅辰 · 午申戌
        "坎": ([2, 4, 6], [8, 10, 0]),      // 寅辰午 · 申戌子
        "艮": ([4, 6, 8], [10, 0, 2]),      // 辰午申 · 戌子寅
        "震": ([0, 2, 4], [6, 8, 10]),      // 子寅辰 · 午申戌
        "巽": ([1, 11, 9], [7, 5, 3]),      // 丑亥酉 · 未巳卯
        "离": ([3, 1, 11], [9, 7, 5]),      // 卯丑亥 · 酉未巳
        "坤": ([7, 5, 3], [1, 11, 9]),      // 未巳卯 · 丑亥酉
        "兑": ([5, 3, 1], [11, 9, 7])       // 巳卯丑 · 亥酉未
    ]

    /// 由六爻（初爻在前）取上卦、下卦下标
    public static func upperIndex(of lines: [Int]) -> Int {
        indexOfTrigram(Array(lines[3..<6]))
    }
    public static func lowerIndex(of lines: [Int]) -> Int {
        indexOfTrigram(Array(lines[0..<3]))
    }

    public static func indexOfTrigram(_ lines: [Int]) -> Int {
        for (i, t) in trigrams.enumerated() where t.lines == lines { return i }
        return 0
    }

    /// 京房八宫卦序：由本宫卦逐爻变出，再取游魂、归魂
    /// 返回「六爻编码 → (宫, 世爻位)」的映射
    public static let palaceMap: [String: (palace: String, shi: Int)] = {
        var map: [String: (String, Int)] = [:]
        for tri in trigrams {
            let base = tri.lines + tri.lines
            var sequence: [(lines: [Int], shi: Int)] = [(base, 6)]
            var current = base
            for n in 1...5 {
                current[n - 1] = current[n - 1] == 1 ? 0 : 1
                sequence.append((current, n))
            }
            var you = sequence[5].lines       // 游魂：五世卦变第四爻
            you[3] = you[3] == 1 ? 0 : 1
            sequence.append((you, 4))
            var gui = you                     // 归魂：游魂卦下卦回归本宫
            gui[0] = base[0]; gui[1] = base[1]; gui[2] = base[2]
            sequence.append((gui, 3))
            for item in sequence {
                map[key(item.lines)] = (tri.name, item.shi)
            }
        }
        return map
    }()

    public static func key(_ lines: [Int]) -> String {
        lines.map(String.init).joined()
    }

    /// 六亲：以卦宫五行为「我」
    public static func liuQin(palaceWuXing: String, lineBranch: Int) -> String {
        let line = branchWuXing[lineBranch]
        if palaceWuXing == line { return "兄弟" }
        if sheng[palaceWuXing] == line { return "子孙" }
        if ke[palaceWuXing] == line { return "妻财" }
        if ke[line] == palaceWuXing { return "官鬼" }
        return "父母"
    }

    /// 伏羲六十四卦名
    public static func name(upper: Int, lower: Int) -> String { names[upper][lower] }
}

/// 一个完整的卦（六爻，初爻在前）
public struct Hexagram: Equatable, Sendable {
    public let lines: [Int]
    public var upper: Int { GuaTables.upperIndex(of: lines) }
    public var lower: Int { GuaTables.lowerIndex(of: lines) }
    public var name: String { GuaTables.name(upper: upper, lower: lower) }
    public var upperName: String { GuaTables.trigrams[upper].name }
    public var lowerName: String { GuaTables.trigrams[lower].name }

    public init(lines: [Int]) {
        precondition(lines.count == 6)
        self.lines = lines
    }

    public init(upper: Int, lower: Int) {
        self.lines = GuaTables.trigrams[lower].lines + GuaTables.trigrams[upper].lines
    }

    /// 变动某一爻（1–6，自初爻起）
    public func changing(_ moving: Int) -> Hexagram {
        changing([moving])
    }

    /// 变动若干爻（1–6，自初爻起）。摇卦可以同时动两爻以上。
    public func changing(_ movingLines: [Int]) -> Hexagram {
        var l = lines
        for m in Set(movingLines) where (1...6).contains(m) {
            l[m - 1] = l[m - 1] == 1 ? 0 : 1
        }
        return Hexagram(lines: l)
    }

    /// 互卦：二三四爻为下卦，三四五爻为上卦
    public var hu: Hexagram {
        let lower = Array(lines[1..<4])
        let upper = Array(lines[2..<5])
        return Hexagram(lines: lower + upper)
    }

    public var palace: String { GuaTables.palaceMap[GuaTables.key(lines)]?.palace ?? "乾" }
    public var shiYao: Int { GuaTables.palaceMap[GuaTables.key(lines)]?.shi ?? 6 }
    public var yingYao: Int { ((shiYao + 2) % 6) + 1 }
}
