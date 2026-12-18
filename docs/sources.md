# Sources

Read on December 17, 2026. A government's guide explains the law but the law decides. Where they disagree, the
rule follows the law and the difference is listed below.

| Place | Law | Read from |
|---|---|---|
| Canada Labour Code | Part III | canada.ca: federal labour standards pages on pay, hours of work, and vacations and holidays |
| Alberta | Employment Standards Code | alberta.ca: employment standards pages |
| British Columbia | Employment Standards Act and Regulation | bclaws.gov.bc.ca, current to December 15, 2026 |
| Manitoba | The Employment Standards Code | web2.gov.mb.ca, current to December 15, 2026, and gov.mb.ca fact sheets |
| New Brunswick | Employment Standards Act | gnb.ca pages; the Act on laws.gnb.ca is current only to January 1, 2024 |
| Newfoundland and Labrador | Labour Standards Act and Regulation 781/96 | assembly.nl.ca |
| Nova Scotia | Labour Standards Code and Minimum Wage Order (General) | nslegislature.ca, novascotia.ca, and the guide to the Code of April 2026 |
| Nunavut | Labour Standards Act and Wages Regulations | nunavutlegislation.ca: the Act as of June 13, 2022, and regulations R-035-2023 and R-020-2025 |
| Quebec | Act respecting labour standards | cnesst.gouv.qc.ca pages |
| Saskatchewan | The Saskatchewan Employment Act | saskatchewan.ca pages |

## Minimum wages

From the law or a government page, except these:

| Place | Rate | Source |
|---|---|---|
| Newfoundland and Labrador | $16.35 from April 1, 2026 | Two law firms' summaries. The government's page wasn't read. |
| Quebec | $16.10 from May 1, 2025 | The CNESST page gives it as the rate before May 2026. The start date is from law firms' summaries. |
| Saskatchewan | $15.35 from October 1, 2025 | Nunavut's 2025 minimum wage report and two summaries. |
| Canada Labour Code | $17.75 from April 1, 2025 | The canada.ca page. |

Not on file, so refused: New Brunswick before April 2026, Nova Scotia before October 2025, Saskatchewan before
October 2025, Quebec before May 2025, the Canada Labour Code before April 2025, Newfoundland and Labrador from
April 2024 to March 2026, and Nunavut from September 2026.

A federally regulated employer pays the province's minimum wage if it is higher. The `CA` rate is only the
federal one.

Nunavut's formula is in `MinimumWage.nunavut`, with the figures from the government's 2025 report: $19.00
becomes $19.75.

## Where sources disagree or aren't clear

* **Nova Scotia, vacation.** The Code gives three weeks and 6% after "more than eight years". The 2026 guide
  gives three weeks in the ninth year, and 6% from the start of the eighth. The rule follows the Code: 6% once
  8 years are complete.
* **Nova Scotia, April 2027.** An amendment of 2026 (chapter 17) starts on April 1, 2027. We haven't read it.
* **Alberta, vacation.** The page gives 6% "after 5 years" in one place and "from the fifth year" in another.
  The rule gives 6% once 5 years are complete.
* **Saskatchewan, vacation pay.** The page gives $28,000 × 3/52 = $1,615.39. The exact figure is $1,615.3846,
  which rounds to $1,615.38. The rule gives $1,615.38. The page may round each week's pay up.
* **Nunavut, vacation.** Three weeks are for "the years of employment following the first five", so the rule
  starts them when the sixth year is complete.
* **Manitoba, overtime.** The Code counts time over 8 hours in a day and over 40 in a week, each minute once.
  The fact sheet's examples match the greater of the two totals, which `Overtime.methods_agree` proves is the
  same.
* **A holiday in the week.** The federal, Saskatchewan and Nunavut rules lower the weekly limit by 8 hours.
  Quebec counts the holiday's normal hours as worked. Alberta doesn't change the limit. For British Columbia,
  Manitoba, New Brunswick, Nova Scotia, and Newfoundland and Labrador we found no rule, so a request with
  `holidays` is refused there.
* **New Brunswick and Newfoundland and Labrador, overtime.** The law sets overtime at 1.5 times the minimum
  wage. The rule never pays an hour of overtime below the employee's own rate.

## Rounding

No law that we read says how to round. Each amount is rounded once, half a cent up.
