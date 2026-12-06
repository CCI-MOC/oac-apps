-- An ACM Policy is applied here, on the hub, and then evaluated separately on
-- each managed cluster by that cluster's governance-policy-framework addon.
-- Argo's concern is whether the hub holds the policy we asked for; whether a
-- spoke has finished evaluating it is ACM's, and ACM signals it through the
-- addon's own Available condition.
--
-- Without this, Argo uses its bundled check, which reads a root policy with no
-- aggregate status.compliant as Progressing. A cluster that cannot evaluate at
-- all then holds the Application's sync open forever: the policy sits in a sync
-- wave, the wave waits for health, and no new sync can start while one is in
-- flight. compliant-dev-infra's hub-audit-logging stopped deploying on
-- 2026-11-24 that way and nobody noticed for ten days, because the Application
-- reads OutOfSync/Progressing rather than failed (MOC-issues, see the PR).
--
-- So: a cluster that has not reported does not block, but a cluster that
-- reports NonCompliant still fails, and a policy no cluster has evaluated is
-- still Progressing rather than quietly Healthy.
hs = {}

if obj.spec ~= nil and obj.spec.disabled == true then
  hs.status = "Healthy"
  hs.message = "Policy is disabled"
  return hs
end

-- ACM replicates a root policy into each placed cluster's namespace, and
-- copies the root's annotations with it, argocd.argoproj.io/tracking-id
-- included. So Argo believes this Application owns those replicas too, and
-- their health counts towards its own. A replica on a cluster that is not
-- evaluating anything would hold the Application at Progressing for as long
-- as the cluster stays that way, which is the same silent yellow this check
-- exists to remove. The root policy's own health already names the clusters
-- being waited on, so a replica adds nothing by repeating it: defer to the
-- root unless the replica is actively reporting a problem.
local replicaOf = nil
if obj.metadata ~= nil and obj.metadata.labels ~= nil then
  replicaOf = obj.metadata.labels["policy.open-cluster-management.io/cluster-name"]
end

if obj.status == nil then
  if replicaOf ~= nil then
    hs.status = "Healthy"
    hs.message = "Replicated to " .. replicaOf .. "; awaiting its evaluation"
    return hs
  end
  hs.status = "Progressing"
  hs.message = "Waiting for the policy to be evaluated"
  return hs
end

-- A root policy carries one entry per placed cluster in status.status.
if obj.status.status ~= nil then
  local reporting = 0
  local compliant = 0
  local pending = {}

  for _, s in ipairs(obj.status.status) do
    local name = s.clustername or "unknown"
    if s.compliant == nil or s.compliant == "" then
      table.insert(pending, name)
    else
      reporting = reporting + 1
      if s.compliant == "Compliant" then
        compliant = compliant + 1
      elseif s.compliant == "Pending" then
        -- ACM's own transient state, for a policy whose dependencies are not
        -- met yet. Not a failure, so do not fail the sync on it.
        table.insert(pending, name)
        reporting = reporting - 1
      else
        hs.status = "Degraded"
        hs.message = name .. " is " .. s.compliant
        return hs
      end
    end
  end

  if reporting == 0 then
    if #pending == 0 then
      hs.status = "Progressing"
      hs.message = "Not placed on any cluster"
    else
      hs.status = "Progressing"
      hs.message = "No cluster has evaluated this policy yet: " ..
        table.concat(pending, ", ")
    end
    return hs
  end

  hs.status = "Healthy"
  if #pending > 0 then
    hs.message = compliant .. " of " .. reporting ..
      " reporting clusters compliant; awaiting " .. table.concat(pending, ", ")
  else
    hs.message = compliant .. " of " .. reporting .. " clusters compliant"
  end
  return hs
end

-- A replicated or single-cluster policy carries only the aggregate.
if obj.status.compliant ~= nil and obj.status.compliant ~= "" then
  if obj.status.compliant == "Compliant" then
    hs.status = "Healthy"
    hs.message = "Compliant"
  elseif obj.status.compliant == "Pending" then
    hs.status = "Progressing"
    hs.message = "Waiting on the policy's dependencies"
  else
    hs.status = "Degraded"
    hs.message = obj.status.compliant
  end
  return hs
end

if replicaOf ~= nil then
  hs.status = "Healthy"
  hs.message = "Replicated to " .. replicaOf .. "; awaiting its evaluation"
  return hs
end

hs.status = "Progressing"
hs.message = "Waiting for the policy to be evaluated"
return hs
