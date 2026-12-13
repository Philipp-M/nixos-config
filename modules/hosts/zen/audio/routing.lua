-- The Nix module declares the graph. Reconcile it when ports or links change.
local routes = Conf.get_section_as_json("zen-audio.routes", Json.Array {}):parse()
local nodes = ObjectManager { Interest { type = "node" } }
local ports = ObjectManager { Interest { type = "port" } }
local links = ObjectManager { Interest { type = "link" } }
local metadata = ObjectManager {
  Interest { type = "metadata", Constraint { "metadata.name", "=", "default" } },
}

local tweeters_key = "zen.audio.tweeters"
local pending = {}

local function reconcile()
  local names = {}
  for node in nodes:iterate() do
    names[tostring(node["bound-id"])] = node.properties["node.name"]
  end

  local endpoints = { ["in"] = {}, out = {} }
  for port in ports:iterate() do
    local props = port.properties
    local name = names[tostring(props["node.id"])]
    local direction = endpoints[props["port.direction"]]
    if name and direction and props["port.name"] then
      direction[name .. ":" .. props["port.name"]] = tostring(port["bound-id"])
    end
  end

  local existing = {}
  for link in links:iterate() do
    local props = link.properties
    local key = tostring(props["link.output.port"]) .. ":" .. tostring(props["link.input.port"])
    existing[key] = link
  end

  local defaults = metadata:lookup()
  local tweeters_on = defaults and defaults:find(0, tweeters_key) == "true"
  for _, route in ipairs(routes) do
    local output = endpoints.out[route.output]
    local input = endpoints["in"][route.input]
    if output and input then
      local key = output .. ":" .. input
      if route.tweeters and not tweeters_on then
        if existing[key] then existing[key]:request_destroy() end
      elseif not existing[key] and not pending[key] then
        local link = Link("link-factory", {
          ["object.linger"] = true,
          ["link.output.port"] = output,
          ["link.input.port"] = input,
        })
        pending[key] = link
        link:activate(Feature.Proxy.BOUND, function (_, err)
          pending[key] = nil
          if err then
            Log.warning("Zen audio: " .. route.output .. " -> " .. route.input .. ": " .. tostring(err))
          end
        end)
      end
    end
  end
end

metadata:connect("object-added", function (_, defaults)
  defaults:connect("changed", function (_, subject, key)
    if subject == 0 and (key == tweeters_key or key == nil) then reconcile() end
  end)
end)

for _, manager in ipairs({ nodes, ports, links, metadata }) do
  manager:connect("objects-changed", reconcile)
  manager:activate()
end
