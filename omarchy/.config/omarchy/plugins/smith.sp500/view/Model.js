.pragma library

var DAY = 86400000

// FRED's CSV: "YYYY-MM-DD,close", oldest first, with an empty close on holidays.
// Anything else (header, error page) is skipped.
function parse(csv) {
  var rows = []
  var lines = String(csv || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    var m = /^(\d{4})-(\d{2})-(\d{2}),(\d{1,7}(?:\.\d+)?)\s*$/.exec(lines[i])
    if (!m) continue
    var close = Number(m[4])
    if (close > 0) rows.push({ time: Date.UTC(+m[1], +m[2] - 1, +m[3]), close: close })
  }
  return rows
}

// The last close on or before a time, or null if it is over 10 days older,
// which means the data has a hole there.
function closeAt(rows, time) {
  for (var i = rows.length - 1; i >= 0; i--) {
    if (rows[i].time <= time) return time - rows[i].time <= 10 * DAY ? rows[i].close : null
  }
  return null
}

function summarize(csv) {
  return trend(parse(csv))
}

// Yahoo's chart JSON, one document per line, as { symbol: trend }. It uses the
// adjusted close, which counts payouts: a fund's price drops by what it pays
// out each December, which looks like a loss and isn't one.
function summarizeFunds(text) {
  var found = {}
  var lines = String(text || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    try {
      var result = JSON.parse(lines[i]).chart.result[0]
      var closes = result.indicators.adjclose[0].adjclose
      var rows = []
      for (var j = 0; j < result.timestamp.length; j++) {
        var close = closes[j]
        // Whole days, so a daylight saving change doesn't shift the comparison.
        var time = Math.floor(result.timestamp[j] / 86400) * DAY
        if (typeof close === "number" && close > 0 && time > 0) rows.push({ time: time, close: close })
      }
      var summary = trend(rows)
      if (summary) found[String(result.meta.symbol)] = summary
    } catch (error) {
      // An empty line or an error page; that symbol stays missing.
    }
  }
  return found
}

// The `lists` setting, keeping only what looks like a ticker.
function cleanLists(value) {
  if (!Array.isArray(value)) return []
  return value.slice(0, 4).map(function(list) {
    if (!Array.isArray(list)) return []
    return list.slice(0, 10)
      .map(function(symbol) { return String(symbol).trim().toUpperCase() })
      .filter(function(symbol) { return /^[A-Z0-9][A-Z0-9.-]{0,9}$/.test(symbol) })
  }).filter(function(list) { return list.length > 0 })
}

function trend(rows) {
  if (!rows.length) return null
  var last = rows[rows.length - 1]
  var yearAgo = new Date(last.time)
  yearAgo.setUTCFullYear(yearAgo.getUTCFullYear() - 1)

  var from30 = closeAt(rows, last.time - 30 * DAY)
  var from12 = closeAt(rows, yearAgo.getTime())
  if (from30 === null || from12 === null) return null

  var days = (last.time - yearAgo.getTime()) / DAY
  return {
    time: last.time,
    month: (last.close / from30 - 1) * 100,
    year: (last.close / from12 - 1) * 100,
    // The compounded 30-day return that would add up to the 12-month one.
    pace: (Math.pow(last.close / from12, 30 / days) - 1) * 100
  }
}

function arrow(percent) {
  if (Math.abs(percent) < 0.05) return "–"
  return percent > 0 ? "▲" : "▼"
}
