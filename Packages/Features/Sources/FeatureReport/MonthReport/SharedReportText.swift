import CoreDomain
import CoreUI

/// What "Compartir el resumen" sends. `docs/product/report.md`, "Sharing as text".
struct SharedReportText {
    let text: String

    init(_ report: MonthReport) {
        let parts = [
            Self.answer(of: report),
            Self.incomeAndSpend(of: report),
            Self.categories(of: report),
            Self.lastMonths(of: report),
            Self.accounts(of: report),
            ["— JustChill"],
        ]
        text = parts.filter { !$0.isEmpty }
            .map { $0.joined(separator: "\n") }
            .joined(separator: "\n\n")
    }

    private static func answer(of report: MonthReport) -> [String] {
        let figure = FigureText(of: report)
        let answer = [figure.title, figure.money?.text].compactMap(\.self).joined(separator: " ")
        return ["Resumen de \(MonthText(report.month).withYear.lowercased())", answer, figure.detail]
            .compactMap(\.self)
    }

    private static func incomeAndSpend(of report: MonthReport) -> [String] {
        if report.isEmpty { return [EmptyReportText(report.month, isCurrent: report.isCurrent).title] }
        guard let income = report.income else { return [] }
        return [
            "Entró: \(MoneyText(income.total, sign: .positive).text)",
            "Salió: \(MoneyText(report.spend).text)",
            report.closing?.text,
        ].compactMap(\.self)
    }

    private static func categories(of report: MonthReport) -> [String] {
        section(
            "En qué se fue",
            rows: report.categories.map { "\($0.name): \(MoneyText($0.spend).text) (\($0.share))" })
    }

    private static func lastMonths(of report: MonthReport) -> [String] {
        guard let lastMonths = report.lastMonths else { return [] }
        return section(
            lastMonths.title(isCurrent: report.isCurrent),
            rows: lastMonths.months.map { past in
                let limit = past.limit.map { " (límite \(SolesText(limit: $0).text))" } ?? ""
                return "\(MonthText(past.month).name): \(MoneyText(past.spend).text)\(limit)"
            })
    }

    private static func accounts(of report: MonthReport) -> [String] {
        section(
            "Con qué pagaste",
            rows: report.accounts.map { "\($0.account.name): \(MoneyText($0.spend).text) (\($0.count))" })
    }

    private static func section(_ title: String, rows: [String]) -> [String] {
        rows.isEmpty ? [] : ["\(title):"] + rows.map { "– \($0)" }
    }
}
