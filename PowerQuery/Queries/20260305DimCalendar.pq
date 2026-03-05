let
  // configurations start
  //Today = Date.From("26/02/2026"),  // today's date or hardcode to a certain date
  Today = Date.From(DateTime.LocalNow()),
 
  //FromYear = 2020,  // set the start year of the date dimension. dates start from 1st of January of this year
  //ToYear = Date.Year(Today),  // set the end year of the date dimension. dates end at 31st of December of this year
// Read min/max dates from Sales table Note: If there are functions that move the dates in the sales tables, this needs to reference the transformed table. rather than the source
MinDate = List.Min(tFactInternetSales[OrderDate]),
MaxDate = List.Max(tFactInternetSales[OrderDate]),
// Convert to years
FromYear = Date.Year(MinDate),
ToYear   = Date.Year(MaxDate),

  StartofFiscalYear = 7,  // set the month number that is start of the financial year. example; if fiscal year start is July, value is 7
  firstDayofWeek = Day.Monday,  // set the week's start day, values: Day.Monday, Day.Sunday....
  // configuration end
  FromDate = #date(FromYear, 1, 1), 
  ToDate = #date(ToYear, 12, 31), 
  Source = List.Dates(FromDate, Duration.Days(ToDate - FromDate) + 1, #duration(1, 0, 0, 0)), 
  #"Converted to Table" = Table.FromList(
    Source, 
    Splitter.SplitByNothing(), 
    null, 
    null, 
    ExtraValues.Error
  ), 
  #"Renamed Columns" = Table.RenameColumns(#"Converted to Table", {{"Column1", "Date"}}), 
  #"Changed Type" = Table.TransformColumnTypes(#"Renamed Columns", {{"Date", type date}}), 
  #"Added Custom DateCalculations" = Table.AddColumn(#"Changed Type", "DateCalculations", each [
      Year = Date.Year([Date]), 
      Start of Year = Date.StartOfYear([Date]), 
      End of Year = Date.EndOfYear([Date]), 
      Month = Date.Month([Date]),
      Month Sort = Date.Month([Date]), 
Month Initial =
let
    m = Date.Month([Date]),
    initials = {"J","F","M","A","M","J","J","A","S","O","N","D"}
in
    initials{m-1},
      Start of Month = Date.StartOfMonth([Date]), 
      End of Month = Date.EndOfMonth([Date]), 
      Days in Month = Date.DaysInMonth([Date]), 
      Day Name = Date.DayOfWeekName([Date]), 
      Day of Week = Date.DayOfWeek([Date], firstDayofWeek) + 1, 
      Day of Month = Date.Day([Date]), 
      Day of Year = Date.DayOfYear([Date]), 
      Month Name = Date.MonthName([Date]), 
      Quarter = Date.QuarterOfYear([Date]), 
      Start of Quarter = Date.StartOfQuarter([Date]), 
      End of Quarter = Date.EndOfQuarter([Date]), 
      Week of Year = Date.WeekOfYear([Date], firstDayofWeek), 
      Week of Month = Date.WeekOfMonth([Date], firstDayofWeek), 
      Start of Week = Date.StartOfWeek([Date], firstDayofWeek), 
      End of Week = Date.EndOfWeek([Date], firstDayofWeek), 
      Age = [Date] - Today, 
      Month Offset = ((Date.Year([Date]) - Date.Year(Today)) * 12)
        + (Date.Month([Date]) - Date.Month(Today)), 
      Year Offset = Date.Year([Date]) - Date.Year(Today), 
      Quarter Offset = ((Date.Year([Date]) - Date.Year(Today)) * 4)
        + (Date.QuarterOfYear([Date]) - Date.QuarterOfYear(Today)),
      Year Month = Date.ToText([Date], "MMM yyyy"),
      Year Month Full= Date.ToText([Date], "MMMMM yyyy"),
      Year Month Code = Date.ToText([Date], "yyyyMM")
    ]), 
  #"Expanded DateCalculations" = Table.ExpandRecordColumn(#"Added Custom DateCalculations", "DateCalculations", {"Year", "Start of Year", "End of Year", "Month", "Month Sort", "Month Initial", "Start of Month", "End of Month", "Days in Month", "Day Name", "Day of Week", "Day of Month", "Day of Year", "Month Name", "Quarter", "Start of Quarter", "End of Quarter", "Week of Year", "Week of Month", "Start of Week", "End of Week", "Age", "Month Offset", "Year Offset", "Quarter Offset", "Year Month", "Year Month Full", "Year Month Code"}, {"Year", "Start of Year", "End of Year", "Month", "Month Sort", "Month Initial", "Start of Month", "End of Month", "Days in Month", "Day Name", "Day of Week", "Day of Month", "Day of Year", "Month Name", "Quarter", "Start of Quarter", "End of Quarter", "Week of Year", "Week of Month", "Start of Week", "End of Week", "Age", "Month Offset", "Year Offset", "Quarter Offset", "Year Month", "Year Month Full", "Year Month Code"}), 
  #"Batch Changed Types" = Table.TransformColumnTypes(#"Expanded DateCalculations",{{"Start of Year", type date}, {"End of Year", type date}, {"Start of Month", type date}, {"End of Month", type date}, {"Start of Quarter", type date}, {"End of Quarter", type date}, {"Start of Week", type date}, {"End of Week", type date}, {"Age", type duration}, {"Month Offset", Int64.Type}, {"Year Offset", Int64.Type}, {"Quarter Offset", Int64.Type}, {"Month", Int64.Type}, {"Year", Int64.Type}, {"Day of Month", Int64.Type}}), 
  #"Added Custom Flags" = Table.AddColumn(
    #"Batch Changed Types", 
    "Added Custom Flags", 
    each [
      Current Month Flag YN = if ([Month Offset] = 0) then "Y" else "N", 
      Current Week Flag YN = if (Today>= [Start of Week] and Today<= [End of Week]) then "Y" else "N",
      TTM Flag YN           = if ([Month Offset] < 1) and [Month Offset] >= - 11 then "Y" else "N", 
      Future Flag YN        = if ( [Date] > Today) then "Y" else "N"
    ]
  ), 
  #"Expanded Custom Flags" = Table.ExpandRecordColumn(#"Added Custom Flags", "Added Custom Flags", {"Current Month Flag YN", "Current Week Flag YN", "Future Flag YN", "TTM Flag YN"}, {"Current Month Flag YN", "Current Week Flag YN", "Future Flag YN", "TTM Flag YN"}),
    #"Only show selected columns" = Table.SelectColumns(#"Expanded Custom Flags",{"Date", "Year", "Month", "Month Sort", "Month Initial", "End of Month", "Day of Month", "Month Name", "Quarter", "Month Offset", "Year Offset", "Quarter Offset", "Year Month", "Year Month Full", "Year Month Code", "Current Month Flag YN", "Current Week Flag YN", "Future Flag YN", "TTM Flag YN"}),
    #"Filtered Rows" = Table.SelectRows(#"Only show selected columns", each ([Future Flag YN] = "N")),
    #"Sorted Rows" = Table.Sort(#"Filtered Rows",{{"Date", Order.Ascending}})
in
    #"Sorted Rows"