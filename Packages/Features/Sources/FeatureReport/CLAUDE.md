# FeatureReport

`MonthReport/` is Resumen and `CategoryReport/` is the page of a Category, both from `docs/product/report.md`.

- Every figure, percentage and order comes from `MonthReport` and `CategoryReport` in `CoreDomain`. Here there are only words, views and how long a bar is (`Amount+BarLength.swift`, `MonthBars`).
- `MonthReportModel.phase` holds the Month on screen, so the title and the figures change together. The Month that was asked for is apart, in `readRequest`.
- What can be shared or opened comes from `model.report`, which is nil without figures.
- A later read that fails keeps what is on screen, unless nothing was ever noted: then it is the same as a first read that failed.
- `LastMonths/` is the section both pages show. The columns turn into rows when the names under the bars do not fit.
- The bars and the limits are drawn with Swift Charts. The names under the bars are our own text: the labels of an axis are cut or left out when they do not fit, and nothing says that it happened.
- A screen starts `observe()` again each time `readAttempt`, or `readRequest` in Resumen, changes.
- No Category, nil, stands for the Spends of "Sin categoría", in `CategoryReportModel` and in `onOpenCategory`.
