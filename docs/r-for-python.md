# R for Python users: running cheat sheet

Add to this whenever a new idiom shows up in the code.

## Basics
| R | Python | Note |
|---|---|---|
| `x <- 5` | `x = 5` | `=` also works, but `<-` is the convention |
| `x[1]` | `x[0]` | **Indexing starts at 1** |
| `x[2:4]` | `x[1:4]` | R ranges include both ends |
| `x[-1]` | `x[1:]` | Negative index *drops* elements |
| `c(1, 2, 3)` | `[1, 2, 3]` | `c()` = combine into a vector |
| `list(a = 1, b = "x")` | `{"a": 1, "b": "x"}` | |
| `function(x) x + 1` | `lambda x: x + 1` | The last expression is returned |
| `TRUE`, `FALSE` | `True`, `False` | |
| `%in%` | `in` / `.isin()` | Vectorised |
| `paste0("a", "b")` | `"a" + "b"` | `paste()` adds a space |
| `sprintf("%d fish", n)` | `f"{n} fish"` | |
| `pkg::fun()` | `pkg.fun()` | Call without `library(pkg)` |

## NA versus NULL
- `NA` is a missing *value* inside a vector, like `np.nan` or `pd.NA`.
  `length(c(1, NA)) == 2`. Test with `is.na()`, never `== NA`.
- `NULL` is *nothing*, like `None`. `length(c(1, NULL)) == 1`.
  Test with `is.null()`.

## Factors
A factor is a categorical variable: a vector with a fixed set of levels.
Like `pd.Categorical`. Models use the levels to build dummy variables, and
the first level is the baseline. `factor(x, levels = c("W", "H"))` sets the
order.

## Pipes
`x |> f() |> g()` is `g(f(x))`. `|>` is built into R 4.1+; `%>%` is the older
magrittr/dplyr pipe and works the same for everyday use. Similar to method
chaining in pandas: `df.query(...).groupby(...)`.

## dplyr next to pandas
| dplyr | pandas |
|---|---|
| `filter(df, a > 1)` | `df[df.a > 1]` / `df.query("a > 1")` |
| `select(df, a, b)` | `df[["a", "b"]]` |
| `mutate(df, c = a + b)` | `df.assign(c=df.a + df.b)` |
| `rename(df, new = old)` | `df.rename(columns={"old": "new"})` |
| `arrange(df, desc(a))` | `df.sort_values("a", ascending=False)` |
| `group_by(df, g) |> summarise(m = mean(a))` | `df.groupby("g").agg(m=("a", "mean"))` |
| `left_join(x, y, by = "id")` | `x.merge(y, on="id", how="left")` |
| `bind_rows(a, b)` | `pd.concat([a, b])` |
| `distinct(df, a, .keep_all = TRUE)` | `df.drop_duplicates("a")` |
| `tidyr::pivot_wider()` | `df.pivot_table()` |

Inside dplyr verbs, bare names refer to columns. `.data$a` says explicitly
"the column a" (needed in package code).

## Formula syntax (`~`)
`~ time` is an unevaluated formula: "model this as a function of time". In
`marked`, `Phi = list(formula = ~time)` gives one survival per occasion;
`~1` is a single constant; `~time * rear` is separate values per occasion for
each rear type; `~flow` would make survival a function of a flow covariate.
Like the right-hand side of a statsmodels formula string.

## How `marked` works
1. `process.data(df, model = "CJS", groups = "rear")`: packages the capture
   histories (`ch` column of "0101" strings) and declares grouping factors.
2. `make.design.data(proc)`: builds a table with one row per parameter per
   occasion per group. Formulas are evaluated against these tables, so
   anything in them (`time`, `rear`, added covariates) can go in a formula.
3. `crm(proc, ddl, model.parameters = list(Phi = ..., p = ...))`: fits by
   maximum likelihood. `hessian = TRUE` gives SEs.
4. `predict(fit, ddl = ddl, se = TRUE)`: estimates on the probability scale.
