# Example

A small package with the `cognitive_complexity` rule turned on and the
threshold set to 5 in [`analysis_options.yaml`](analysis_options.yaml):

```yaml
plugins:
  dart_cognitive_complexity:
    path: ../ # in your own project: version: ^2.0.2
    diagnostics:
      cognitive_complexity: true

cognitive_complexity:
  threshold: 5
```

[`lib/orders.dart`](lib/orders.dart) has one function that scores 8 and the
same logic split into two functions that score 1 and 3. Run `dart analyze` in
this folder:

```text
error - lib/orders.dart:3:8 - Refactor this function to reduce its Cognitive Complexity from 8 to 5 - cognitive_complexity
```
