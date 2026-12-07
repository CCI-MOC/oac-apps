-- Cases for files/health-checks/policy.lua, at schwesig's suggestion on
-- CCI-MOC/oac-apps#365: the check had grown branchy enough that reading it was
-- no longer a reliable way to know what it does.
--
-- Argo CD runs the health check with the resource in a global `obj` and takes
-- the table it returns, so that is how these run it too. No framework, because
-- a dependency to assert on thirteen tables is a worse trade than a loop.
--
-- Run: lua charts/openshift-gitops/tests/policy_health_test.lua
--      (scripts/lua-test-all.sh does this for every *_test.lua)

local here = arg[0]:match("^(.*)/[^/]*$") or "."
local subject = here .. "/../files/health-checks/policy.lua"

local function health(obj)
  local chunk = assert(loadfile(subject))
  _G.obj = obj
  local hs = chunk()
  _G.obj = nil
  return hs
end

-- Shorthands, so a case reads as the situation rather than as ACM's schema.
local function root(...)
  return { status = { status = { ... } } }
end
local function on(clustername, compliant)
  return { clustername = clustername, compliant = compliant }
end
local function replica(name, status)
  local o = {
    metadata = { labels = { ["policy.open-cluster-management.io/cluster-name"] = name } },
  }
  o.status = status
  return o
end

local cases = {
  {
    it = "calls a disabled policy healthy, since nobody is waiting on it",
    obj = { spec = { disabled = true } },
    status = "Healthy",
  },

  -- The bug #365 fixes. A replica inherits the root's tracking-id, so Argo
  -- counts its health as the Application's, and a cluster that is not
  -- evaluating would hold the whole Application at Progressing.
  {
    it = "defers to the root when a replica has no status at all",
    obj = replica("andalusia", nil),
    status = "Healthy",
    message = "Replicated to andalusia; awaiting its evaluation",
  },
  {
    it = "defers to the root when a replica has a status but no verdict",
    obj = replica("andalusia", {}),
    status = "Healthy",
    message = "Replicated to andalusia; awaiting its evaluation",
  },
  {
    it = "still reports a replica that is actively failing",
    obj = replica("andalusia", { compliant = "NonCompliant" }),
    status = "Degraded",
  },
  {
    it = "still reports a replica that is compliant",
    obj = replica("andalusia", { compliant = "Compliant" }),
    status = "Healthy",
  },

  -- A root policy, which is the only kind carrying status.status.
  {
    it = "waits on a root policy with no status",
    obj = {},
    status = "Progressing",
    message = "Waiting for the policy to be evaluated",
  },
  {
    it = "counts the clusters of a wholly compliant root policy",
    obj = root(on("local-cluster", "Compliant"), on("workload0", "Compliant")),
    status = "Healthy",
    message = "2 of 2 clusters compliant",
  },
  {
    it = "fails a root policy the moment one cluster is NonCompliant",
    obj = root(on("local-cluster", "Compliant"), on("workload0", "NonCompliant")),
    status = "Degraded",
    message = "workload0 is NonCompliant",
  },
  {
    it = "names the cluster in the failure, not just the count",
    obj = root(on("andalusia", "NonCompliant")),
    status = "Degraded",
    message = "andalusia is NonCompliant",
  },

  -- ACM's Pending is a policy whose dependencies are unmet. Not a failure, and
  -- not something to fail a sync wave on.
  {
    it = "treats Pending as awaited rather than failed",
    obj = root(on("local-cluster", "Compliant"), on("workload0", "Pending")),
    status = "Healthy",
    message = "1 of 1 reporting clusters compliant; awaiting workload0",
  },
  {
    it = "treats a cluster with no verdict yet as awaited",
    obj = root(on("local-cluster", "Compliant"), on("workload0", nil)),
    status = "Healthy",
    message = "1 of 1 reporting clusters compliant; awaiting workload0",
  },
  {
    it = "progresses when no cluster has reported yet",
    obj = root(on("local-cluster", nil), on("workload0", "Pending")),
    status = "Progressing",
    message = "No cluster has evaluated this policy yet: local-cluster, workload0",
  },
  {
    it = "says so when a root policy is placed nowhere",
    obj = root(),
    status = "Progressing",
    message = "Not placed on any cluster",
  },
  {
    it = "falls back to a cluster name of unknown",
    obj = root(on(nil, "NonCompliant")),
    status = "Degraded",
    message = "unknown is NonCompliant",
  },

  -- A single-cluster or replicated policy carries only the aggregate.
  {
    it = "reads an aggregate Compliant",
    obj = { status = { compliant = "Compliant" } },
    status = "Healthy",
  },
  {
    it = "reads an aggregate Pending as progressing, not failed",
    obj = { status = { compliant = "Pending" } },
    status = "Progressing",
  },
  {
    it = "reads an aggregate NonCompliant",
    obj = { status = { compliant = "NonCompliant" } },
    status = "Degraded",
  },
  {
    it = "ignores an empty aggregate rather than reading it as a verdict",
    obj = { status = { compliant = "" } },
    status = "Progressing",
    message = "Waiting for the policy to be evaluated",
  },
}

local failed = 0
for _, c in ipairs(cases) do
  local ok, hs = pcall(health, c.obj)
  local why = nil
  if not ok then
    why = "raised: " .. tostring(hs)
  elseif hs == nil or hs.status == nil then
    why = "returned no status"
  elseif hs.status ~= c.status then
    why = "status " .. tostring(hs.status) .. ", wanted " .. c.status
  elseif c.message ~= nil and hs.message ~= c.message then
    why = "message\n       got:    " .. tostring(hs.message) ..
      "\n       wanted: " .. c.message
  end
  if why then
    failed = failed + 1
    print("not ok  " .. c.it .. "\n       " .. why)
  else
    print("ok      " .. c.it)
  end
end

print(string.format("\n%d cases, %d failed", #cases, failed))
os.exit(failed == 0 and 0 or 1)
