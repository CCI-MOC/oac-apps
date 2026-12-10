<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# node-labels

Declaratively manage node labels via patch-operator Patch resources

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"node-labels"` | Namespace that holds the ServiceAccount, RBAC, and Patch resources. |

### Rules

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| rules | list | See the individual settings below. | List of node-label rules. Each rule renders one patch-operator Patch CR that strategic-merges the given labels onto the matching nodes. A strategic merge only sets the listed keys, so labels applied by the installer or by operators are left untouched, and patch-operator continuously re-applies them on drift.  Each rule targets nodes EITHER by selector (matchLabels / matchExpressions) OR by explicit nodeNames -- exactly one mode, never both. Every rule must set a name and at least one of labels / labelTemplates; the template fails closed otherwise.  labels are literal key/value pairs. labelTemplates are patch-operator Go templates evaluated per matched node at apply time, with the target node available as (index . 0) -- use this for per-node values. |
