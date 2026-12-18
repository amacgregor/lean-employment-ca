# Sources

Read on December 17 and 18, 2026. A government's guide explains the law but the law decides. Where they disagree, the
rule follows the law and the difference is listed below.

| Place | Law | Read from |
|---|---|---|
| Canada Labour Code | Part III, and the Canada Labour Standards Regulations | The Code, current to November 29, 2026, the Regulations, and the canada.ca pages on pay, hours of work, and vacations and holidays |
| Alberta | Employment Standards Code | alberta.ca: employment standards pages |
| British Columbia | Employment Standards Act and Regulation | bclaws.gov.bc.ca, current to December 15, 2026 |
| Manitoba | The Employment Standards Code | web2.gov.mb.ca, current to December 15, 2026, and gov.mb.ca fact sheets |
| New Brunswick | Employment Standards Act | gnb.ca pages; the Act on laws.gnb.ca is current only to January 1, 2024 |
| Newfoundland and Labrador | Labour Standards Act and Regulation 781/96 | assembly.nl.ca, and the government's guide "Your Rights at Work" |
| Nova Scotia | Labour Standards Code and Minimum Wage Order (General) | nslegislature.ca, novascotia.ca, and the guide to the Code of April 2026 |
| Northwest Territories | Employment Standards Act and Regulations | The Act, and the Regulations as amended by R-092-2026 |
| Nunavut | Labour Standards Act and Wages Regulations | nunavutlegislation.ca: the Act as of June 13, 2022, and regulations R-035-2023 and R-020-2025 |
| Ontario | Employment Standards Act, 2000 | ontario.ca: the guide's pages on minimum wage, overtime, public holidays and vacation. The Act wasn't read. |
| Prince Edward Island | Employment Standards Act (E-6.3) | The Act, current to June 30, 2026 |
| Quebec | Act respecting labour standards | cnesst.gouv.qc.ca pages |
| Saskatchewan | The Saskatchewan Employment Act | saskatchewan.ca pages |
| Yukon | Employment Standards Act | Fact sheets of September 2021 (general) and May 2023 (holiday pay), and the yukon.ca minimum wage page. The Act wasn't read. |

## Minimum wages

From the law or a government page, except these:

| Place | Rate | Source |
|---|---|---|
| Prince Edward Island | Every rate | The government's news releases of October 2023, September 2024, April 2025, March 2026 and April 2026, as its search page lists them. The minimum wage order wasn't read. |
| Yukon | $17.94 from April 1, 2025 | The yukon.ca page gives the rate, and says that the rate changes each April 1. Nunavut's report gives the date. |

The rates of the Canada Labour Code, New Brunswick, Nova Scotia, the Northwest Territories, Quebec, Saskatchewan
and Yukon are from the governments' news releases. New Brunswick's $15.30 of April 2024 is from its Department
of Finance's review of 2024. Newfoundland and Labrador's rates are from the table of its Statistics Agency.

Not on file, so refused: Quebec before May 2024, and Nunavut from September 2026. News sites give $20.17 for
Nunavut. We haven't found the government's notice.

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
* **Canada Labour Code, overtime.** The Code pays overtime for hours over 8 in a day or 40 in a week. The
  canada.ca page says to take the greater of the daily and weekly totals. `Overtime.methods_agree` proves that
  this counts each hour once.
* **Manitoba, overtime.** The Code counts time over 8 hours in a day and over 40 in a week, each minute once.
  The fact sheet's examples match the greater of the two totals, which `Overtime.methods_agree` proves is the
  same.
* **A holiday in the week.** The federal, Saskatchewan, Nunavut and Yukon rules lower the weekly limit by
  8 hours, and so does the Northwest Territories' Act. Quebec and Manitoba (section 24 of the Code) count the normal hours of a holiday not worked as worked.
  Alberta and Ontario don't change the limit. New Brunswick leaves the hours worked on the holiday out of the
  week (section 19(2)), and the limit stays at 44 hours. A request with `holidays` is refused in four places.
  The laws of Nova Scotia, Newfoundland and Labrador, and Prince Edward Island don't say how a holiday changes
  the week. British Columbia's guide counts the time worked on the holiday in the week and gives the employee
  the greater of the holiday premium and the overtime, which the rules don't do yet.
* **Yukon, vacation.** The yukon.ca page gives two weeks and 4%, with no step for longer service.
* **Reporting pay, Alberta.** Three hours at the minimum wage, from the alberta.ca page on hours of work.
* **Reporting pay, Newfoundland and Labrador.** The guide pays the time worked, and the rest of three hours at
  the minimum wage. A shift scheduled for less than three hours is paid as worked.
* **Yukon, fact sheets.** They are from 2021 and 2023. A later change to the Act would not be in the rules.
* **Prince Edward Island, holiday pay.** An employee loses the holiday only by an absence on both the work day
  before and the work day after. `absent` means one of the two, so it changes nothing there.
* **Ontario, holiday pay.** The wages for the calculation include the vacation pay payable for the four weeks.
  The caller adds it to `wages`. An employee who doesn't qualify is still paid 1.5 times for work on the
  holiday.
* **Northwest Territories and Nunavut, vacation.** Three weeks and 6% are for the sixth year and after.
* **New Brunswick and Newfoundland and Labrador, overtime.** The law sets overtime at 1.5 times the minimum
  wage. The rule never pays an hour of overtime below the employee's own rate.

## Sources for the other overtime rules

* **The hourly rate of a wage by the week or month.** British Columbia: section 1 of the Act, "regular wage".
  For Manitoba it is section 1 of the Code, "regular wage rate". Saskatchewan: the saskatchewan.ca pages on overtime for
  employees paid by the week, by the month, and by another basis than time. Yukon, Ontario and Quebec: the
  examples in the fact sheet and the guides.
* **Saskatchewan, a day of 10 hours.** The saskatchewan.ca page: for an employee scheduled for four days of
  10 hours in a week.
* **Nova Scotia, groups.** The Minimum Wage Order (General), section 10. For construction, sections 6 and 7 of
  the Minimum Wage Order (Construction and Property Maintenance): 110 hours in two weeks, then 1.5 times the
  regular hourly rate.
* **Alberta, groups.** The table on the alberta.ca page on overtime, which also gives the greater of the
  daily and the monthly overtime for the groups with 191 hours a month. Firefighters and caregivers aren't in
  the rules.
* **Federal, drivers.** The canada.ca page on hours of work, for the Motor Vehicle Operators Hours of Work
  Regulations: 9 hours a day and 45 a week in a city, 60 a week on the highway, and 36 and 50 in a week with a
  holiday. Days of mixed work aren't in the rules.
* **Quebec, groups.** The CNESST page on the standard work week: 44, 47, 55 and 60 hours.
* **Ontario, groups.** The ontario.ca guide to industries and jobs with special rules. We read all eight
  pages. The limits are on four of them: manufacturing and construction, transportation, hospitality, and
  agriculture. The other four name jobs that get no overtime pay, and give no other limit. The rules don't
  decide whether a job is exempt.
* **Ontario, two rates.** The guide's example: an hour of overtime pays 1.5 times the rate of the work in that
  hour.
* **British Columbia, a holiday that was worked.** The interpretation guide to section 40: the time counts for
  the week, and time that is both on the holiday and over 40 hours is paid 1.5 times once.
* **The hourly rate, more places.** Federal: section 20 of the Regulations. The Northwest Territories:
  section 9(3) and (4) of the Act. Alberta: the alberta.ca page on overtime, because the Code couldn't be
  fetched. The laws of Nova Scotia, Prince Edward Island and Nunavut give no rule.
* **Work on a day off in a week with a holiday.** Nunavut's Act, section 26, and the Northwest Territories'
  Act, section 23(3): double. Yukon's fact sheet, for section 32: the overtime rate.
* **Averaging.** Federal: section 6 of the Regulations, with 8 hours less for each holiday. Nova Scotia: the
  guide's fixed cycle. Prince Edward Island: section 25. Ontario: the guide, 2 to 4 weeks. Quebec: the CNESST
  page on staggered hours. British Columbia: section 37, as the interpretation guide gives it. Alberta: the
  page on averaging arrangements. Saskatchewan: the page on modified work arrangements. Manitoba: section 11.1.
  New Brunswick and Newfoundland and Labrador have no averaging. The Northwest Territories (section 11) and
  Nunavut (section 7) leave the terms to a permit, and Yukon's sections 10 and 11 weren't read, so the
  territories are refused.
* **Nova Scotia, the overtime rate.** Section 10(1) of the order gives 1.5 times the minimum wage. Section 40(4)
  of the Code gives 1.5 times the employee's wage, and the rule follows the Code.
* **Quebec.** The CNESST page: premiums for a shift aren't in the rate, and the hours of vacation and of
  holidays count as worked. The caller gives the rate without premiums, and those hours in `holidayMinutes`.

## Rounding

No law that we read says how to round. Each amount is rounded once, half a cent up.
