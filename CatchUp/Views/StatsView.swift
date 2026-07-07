import Charts
import SwiftData
import SwiftUI

/// Statistiques de lecture : tuiles récap, série des 14 derniers jours
/// (une seule série → une seule teinte, l'accent de l'app) et streak.
struct StatsView: View {
    @Query private var articles: [Article]

    private struct DayCount: Identifiable {
        let date: Date
        let count: Int
        var id: Date { date }
    }

    private var readArticles: [Article] {
        articles.filter(\.isRead)
    }

    private var minutesRead: Int {
        readArticles.reduce(0) { $0 + $1.estimatedMinutes }
    }

    /// Nombre d'articles lus par jour sur les 14 derniers jours.
    private var dailyReads: [DayCount] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        var counts: [Date: Int] = [:]
        for article in readArticles {
            guard let dateRead = article.dateRead else { continue }
            let day = calendar.startOfDay(for: dateRead)
            counts[day, default: 0] += 1
        }
        return (0..<14).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return DayCount(date: day, count: counts[day] ?? 0)
        }
        .sorted { $0.date < $1.date }
    }

    /// Jours consécutifs (en remontant depuis aujourd'hui) avec au moins une lecture.
    private var streak: Int {
        let calendar = Calendar.current
        let readDays = Set(readArticles.compactMap { article in
            article.dateRead.map { calendar.startOfDay(for: $0) }
        })
        var day = calendar.startOfDay(for: .now)
        var count = 0
        while readDays.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    statTiles
                    chartCard
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Stats")
        }
    }

    private var statTiles: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            statTile(value: "\(readArticles.count)", label: "articles lus", icon: "checkmark.circle.fill")
            statTile(value: "\(articles.count - readArticles.count)", label: "à lire", icon: "book.fill")
            statTile(value: "\(minutesRead) min", label: "de lecture", icon: "clock.fill")
            statTile(
                value: streak > 0 ? "\(streak) jour\(streak > 1 ? "s" : "")" : "—",
                label: "de suite",
                icon: "flame.fill"
            )
        }
    }

    private func statTile(value: String, label: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(Color.accentColor)
            Text(value)
                .font(.system(.title2, design: .rounded, weight: .bold))
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .catchUpCard()
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Lectures des 14 derniers jours")
                .font(.headline)

            Chart(dailyReads) { day in
                BarMark(
                    x: .value("Jour", day.date, unit: .day),
                    y: .value("Articles lus", day.count),
                    width: .ratio(0.55)
                )
                .foregroundStyle(Color.accentColor)
                .cornerRadius(4)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 3)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                }
            }
            .chartYAxis {
                AxisMarks(position: .trailing) { value in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .frame(height: 200)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .catchUpCard()
    }
}
