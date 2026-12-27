import Foundation

enum AttackValidationError: LocalizedError {
    case endBeforeStart
    case futureDate
    case overlapsExisting
    case activeAttackExists

    var errorDescription: String? {
        switch self {
        case .endBeforeStart:
            return "结束时间必须晚于开始时间。"
        case .futureDate:
            return "补记时间不能晚于现在。"
        case .overlapsExisting:
            return "这段时间和已有发作重叠了。"
        case .activeAttackExists:
            return "请先完成当前进行中的发作，再补记历史记录。"
        }
    }
}

