// ============================================================================
// Power Query M — Load & Transform All Tables
// Power BI: Home > Transform Data > New Source > Blank Query > Advanced Editor
// Paste each section as a separate query, then rename queries.
// ============================================================================

// ---------------------------------------------------------------------------
// QUERY 1: fact_sales
// ---------------------------------------------------------------------------
let
    Source = Csv.Document(
        File.Contents("D:\New folder\sales-revenue-intelligence-platform\data\raw\fact_sales.csv"),
        [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]
    ),
    PromotedHeaders = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    ChangedTypes = Table.TransformColumnTypes(PromotedHeaders,{
        {"SalesID", type text},
        {"Date", type date},
        {"ProductID", type text},
        {"RepID", type text},
        {"CustomerID", type text},
        {"Quantity", Int64.Type},
        {"Discount_Percent", type number},
        {"Sales_Channel", type text},
        {"Payment_Method", type text},
        {"Shipping_Cost", type number}
    })
in
    ChangedTypes


// ---------------------------------------------------------------------------
// QUERY 2: dim_products
// ---------------------------------------------------------------------------
let
    Source = Csv.Document(
        File.Contents("D:\New folder\sales-revenue-intelligence-platform\data\raw\dim_products.csv"),
        [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]
    ),
    PromotedHeaders = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    ChangedTypes = Table.TransformColumnTypes(PromotedHeaders,{
        {"ProductID", type text},
        {"ProductName", type text},
        {"Category", type text},
        {"SubCategory", type text},
        {"UnitCost", type number},
        {"UnitPrice", type number},
        {"Supplier", type text},
        {"LaunchDate", type date}
    })
in
    ChangedTypes


// ---------------------------------------------------------------------------
// QUERY 3: dim_sales_reps
// ---------------------------------------------------------------------------
let
    Source = Csv.Document(
        File.Contents("D:\New folder\sales-revenue-intelligence-platform\data\raw\dim_sales_reps.csv"),
        [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]
    ),
    PromotedHeaders = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    ChangedTypes = Table.TransformColumnTypes(PromotedHeaders,{
        {"RepID", type text},
        {"RepName", type text},
        {"Region", type text},
        {"Experience_Level", type text},
        {"Monthly_Target_Sales", type number},
        {"JoiningDate", type date}
    })
in
    ChangedTypes


// ---------------------------------------------------------------------------
// QUERY 4: dim_customers
// ---------------------------------------------------------------------------
let
    Source = Csv.Document(
        File.Contents("D:\New folder\sales-revenue-intelligence-platform\data\raw\dim_customers.csv"),
        [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]
    ),
    PromotedHeaders = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    ChangedTypes = Table.TransformColumnTypes(PromotedHeaders,{
        {"CustomerID", type text},
        {"CustomerName", type text},
        {"Segment", type text},
        {"City", type text},
        {"State", type text},
        {"CustomerLifetimeValue", type number}
    })
in
    ChangedTypes


// ---------------------------------------------------------------------------
// QUERY 5: dim_date  (generated calendar — no CSV needed)
// ---------------------------------------------------------------------------
let
    StartDate = #date(2023, 1, 1),
    EndDate   = #date(2026, 12, 31),
    DayCount  = Duration.Days(EndDate - StartDate) + 1,
    DateList  = List.Dates(StartDate, DayCount, #duration(1, 0, 0, 0)),
    TableFromList = Table.FromList(DateList, Splitter.SplitByNothing(), {"FullDate"}, null, ExtraValues.Error),
    AddYear       = Table.AddColumn(TableFromList, "Year",       each Date.Year([FullDate]),   Int64.Type),
    AddQuarter    = Table.AddColumn(AddYear,      "Quarter",    each Date.QuarterOfYear([FullDate]), Int64.Type),
    AddMonth      = Table.AddColumn(AddQuarter,   "Month",      each Date.Month([FullDate]),  Int64.Type),
    AddMonthName  = Table.AddColumn(AddMonth,      "MonthName",  each Date.MonthName([FullDate]), type text),
    AddDay        = Table.AddColumn(AddMonthName,  "DayOfMonth", each Date.Day([FullDate]),    Int64.Type),
    AddDOW        = Table.AddColumn(AddDay,        "DayOfWeek",  each Date.DayOfWeek([FullDate], Day.Monday), Int64.Type),
    AddDayName    = Table.AddColumn(AddDOW,         "DayName",    each Date.DayOfWeekName([FullDate], Day.Monday), type text),
    AddWeek       = Table.AddColumn(AddDayName,    "WeekOfYear", each Date.WeekOfYear([FullDate]), Int64.Type),
    AddWeekend    = Table.AddColumn(AddWeek,        "IsWeekend",  each Date.DayOfWeek([FullDate], Day.Monday) >= 5, type logical),
    AddHoliday    = Table.AddColumn(AddWeekend,     "IsHolidaySeason", each Date.Month([FullDate]) >= 11, type logical),
    AddYearMonth  = Table.AddColumn(AddHoliday,     "YearMonth",  each Date.ToText([FullDate], "yyyy-MM"), type text),
    AddDateSK     = Table.AddColumn(AddYearMonth,   "DateSK",     each Number.From(Date.ToText([FullDate], "yyyyMMdd")), Int64.Type)
in
    AddDateSK


// ---------------------------------------------------------------------------
// QUERY 6: UserRegionMapping (RLS bridge table)
// ---------------------------------------------------------------------------
let
    Source = Csv.Document(
        File.Contents("D:\New folder\sales-revenue-intelligence-platform\powerbi\rls\UserRegionMapping.csv"),
        [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]
    ),
    PromotedHeaders = Table.PromoteHeaders(Source, [PromoteAllScalars=true])
in
    PromotedHeaders

// NOTE: Update all File.Contents paths if you clone the repo to a different folder.
// Tip: Use a Parameter query "RootPath" for portability:
//   RootPath = "D:\New folder\sales-revenue-intelligence-platform"
//   Then: File.Contents(RootPath & "\data\raw\fact_sales.csv")
