import Foundation

let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Jakarta")!
    return c
}()

func local(_ s: String) -> Date {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = cal.timeZone
    f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
    return f.date(from: s)!
}
