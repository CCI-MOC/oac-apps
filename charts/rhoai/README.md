<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# rhoai

Install Red Hat OpenShift AI operator

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| enabled | bool | `true` | Whether rhoai is enabled. |
| namespace | string | `"redhat-ods-operator"` | Namespace where the rhoai resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `false` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.name | string | `"rhods-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |
| subscription.channel | string | `""` | Picked from `channels` by rhoaiVersion unless a cluster sets this, so moving a cluster to 3 does not also require remembering the channel. |
| subscription.channels | object | See the individual settings below. | Settings for channels. |
| subscription.channels.2 | string | `"stable"` | OLM channel used when installing version 2. |
| subscription.channels.3 | string | `"stable-3.5"` | OLM channel used when installing version 3. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| rhoaiVersion | int | `2` | Which RHOAI major to install. 3 cannot be reached by upgrading an installed 2, so a cluster only moves this after 2 has been uninstalled from it; see uninstall-rhoai-2x.sh. The two majors differ enough -- DataScienceCluster moved to v2, components were renamed and dropped, OdhDashboardConfig is gone that each has its own templates under templates/v2 and templates/v3, and its own block under dataScienceCluster below. |
| applicationsNamespace | string | `"redhat-ods-applications"` | Namespace where RHOAI applications run. |
| enabledHardwareProfiles | list | `[]` | Names from `hardwareProfiles` to render as HardwareProfile resources. Empty renders none; names not listed under `hardwareProfiles` are ignored. |

### Data science cluster

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| dataScienceCluster | object | See the individual settings below. | Settings for data science cluster. |
| dataScienceCluster.name | string | `"default-dsc"` | Name of data science cluster. |
| dataScienceCluster.v2 | object | See the individual settings below. | RHOAI 2.x. Components take Managed or Removed; kueue also takes Unmanaged, which hands the queues to the kueue-operator chart. |
| dataScienceCluster.v2.components | object | See the individual settings below. | Settings for components. |
| dataScienceCluster.v2.components.codeflare | string | `"Managed"` | RHOAI component codeflare: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v2.components.dashboard | string | `"Managed"` | RHOAI component dashboard: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v2.components.datasciencepipelines | string | `"Managed"` | RHOAI component datasciencepipelines: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v2.components.kserve | string | `"Managed"` | RHOAI component kserve: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v2.components.kueue | string | `"Managed"` | RHOAI component kueue: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v2.components.modelmeshserving | string | `"Managed"` | RHOAI component modelmeshserving: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v2.components.modelregistry | string | `"Removed"` | RHOAI component modelregistry: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v2.components.ray | string | `"Managed"` | RHOAI component ray: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v2.components.trainingoperator | string | `"Managed"` | RHOAI component trainingoperator: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v2.components.trustyai | string | `"Managed"` | RHOAI component trustyai: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v2.components.workbenches | string | `"Managed"` | RHOAI component workbenches: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v2.kserve | object | See the individual settings below. | Settings for kserve. |
| dataScienceCluster.v2.kserve.defaultDeploymentMode | string | `"Serverless"` | Serverless or RawDeployment. RHOAI 3.x removed Serverless. |
| dataScienceCluster.v2.kserve.serving | object | See the individual settings below. | Settings for serving. |
| dataScienceCluster.v2.kserve.serving.managementState | string | `"Managed"` | Whether the operator manages serving (Managed) or leaves it alone (Unmanaged). |
| dataScienceCluster.v2.kserve.serving.name | string | `"knative-serving"` | Name of serving. |
| dataScienceCluster.v2.kserve.serving.certificateType | string | `"SelfSigned"` | Certificate type for the KServe ingress gateway, written to spec.components.kserve.serving.ingressGateway.certificate.type, e.g. `SelfSigned` or `OpenshiftDefaultIngress`. |
| dataScienceCluster.v2.modelregistry | object | See the individual settings below. | Settings for modelregistry. |
| dataScienceCluster.v2.modelregistry.registriesNamespace | string | `"rhoai-model-registries"` | Set even when modelregistry is Removed; the CRD requires the field. |
| dataScienceCluster.v3 | object | See the individual settings below. | RHOAI 3.x. Components take Managed or Removed, except kueue; see below. |
| dataScienceCluster.v3.components | object | See the individual settings below. | Settings for components. |
| dataScienceCluster.v3.components.aigateway | string | `"Removed"` | RHOAI component aigateway: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v3.components.aipipelines | string | `"Managed"` | Renamed from datasciencepipelines in 3.x. |
| dataScienceCluster.v3.components.dashboard | string | `"Managed"` | RHOAI component dashboard: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v3.components.feastoperator | string | `"Removed"` | RHOAI component feastoperator: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v3.components.kserve | string | `"Managed"` | RHOAI component kserve: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v3.components.kueue | string | `"Unmanaged"` | Managed is rejected at runtime by the 3.x operator, which keeps the value only so a 2.x DataScienceCluster still converts. Unmanaged hands the queues to the kueue-operator chart, which is the only way to run Kueue under 3.x. |
| dataScienceCluster.v3.components.llamastackoperator | string | `"Removed"` | Superseded by ogx, and carried in 3.5 only for backward compatibility. |
| dataScienceCluster.v3.components.mcplifecycleoperator | string | `"Removed"` | RHOAI component mcplifecycleoperator: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v3.components.mlflowoperator | string | `"Removed"` | RHOAI component mlflowoperator: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v3.components.modelregistry | string | `"Removed"` | RHOAI component modelregistry: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v3.components.ogx | string | `"Removed"` | Needs Service Mesh 3.x and the Connectivity Link operator, neither of which a cluster installs for 3.x otherwise. |
| dataScienceCluster.v3.components.ray | string | `"Managed"` | RHOAI component ray: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v3.components.sparkoperator | string | `"Removed"` | RHOAI component sparkoperator: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v3.components.trainer | string | `"Managed"` | Kubeflow Trainer v2, which replaces trainingoperator. The latter is supported only through 3.5's full-support phase, so clusters start on the replacement rather than migrating later. |
| dataScienceCluster.v3.components.trainingoperator | string | `"Removed"` | RHOAI component trainingoperator: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v3.components.trustyai | string | `"Managed"` | RHOAI component trustyai: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v3.components.workbenches | string | `"Managed"` | RHOAI component workbenches: Managed deploys and manages it, Removed leaves it out. |
| dataScienceCluster.v3.aigateway | object | See the individual settings below. | Settings for aigateway. |
| dataScienceCluster.v3.aigateway.batchGateway | string | `"Removed"` | Management state of the AI Gateway batch gateway component: `Managed` or `Removed`. |
| dataScienceCluster.v3.kserve | object | See the individual settings below. | Settings for kserve. |
| dataScienceCluster.v3.kserve.rawDeploymentServiceConfig | string | `"Headless"` | 3.x dropped Serverless, so there is no deployment mode to choose and no knative stack to configure: RawDeployment is the only mode. |
| dataScienceCluster.v3.kserve.nim | string | `"Managed"` | Management state of KServe NIM (NVIDIA Inference Microservices) support: `Managed` or `Removed`. |
| dataScienceCluster.v3.kserve.modelsAsService | string | `"Removed"` | Deprecated in favour of aigateway; the operator blocks re-enabling it once Removed, so it stays off from the start. |
| dataScienceCluster.v3.kserve.wva | string | `"Removed"` | Management state of KServe Workload Variant Autoscaler (WVA): `Managed` or `Removed`. |
| dataScienceCluster.v3.kueue | object | See the individual settings below. | Settings for kueue. |
| dataScienceCluster.v3.kueue.autoCreateQueues | bool | `false` | The operator would otherwise create a default ClusterQueue, LocalQueue and ResourceFlavor behind Argo's back. The kueue-operator chart owns those instead, so they stay in git. |
| dataScienceCluster.v3.modelregistry | object | See the individual settings below. | Settings for modelregistry. |
| dataScienceCluster.v3.modelregistry.registriesNamespace | string | `"rhoai-model-registries"` | Namespace holding the model registry registries (spec.components.modelregistry.registriesNamespace). Required by the CRD even when modelregistry is Removed. |

### Dashboard config

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| dashboardConfig | object | See the individual settings below. | 2.x only; 3.x has no OdhDashboardConfig. The dashboard owns the rest of the resource, so only the fields listed here are managed by the chart. |
| dashboardConfig.disableHardwareProfiles | bool | `false` | Whether the 2.x dashboard hides hardware profiles (OdhDashboardConfig spec.dashboardConfig.disableHardwareProfiles). 3.x has no OdhDashboardConfig. |

### Hardware profiles

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| hardwareProfiles | list | See the individual settings below. | Settings for hardware profiles. |
