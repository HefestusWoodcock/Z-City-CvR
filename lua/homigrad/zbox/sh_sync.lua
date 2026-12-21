ZBox = ZBox or {}
---@type table<string, ZBOX_PLUGIN>
ZBox.Plugins = ZBox.Plugins or {}
ZBox.Maps = {
    ["rp_truenorth_v1a"] = true,
}

local ZBoxClientReadyNetMsg = "ClientIsReadyForZBoxSync"
local ZBoxSyncNetMsg = "SyncZBoxPluginToClient"

if SERVER then

    util.AddNetworkString(ZBoxClientReadyNetMsg)
    util.AddNetworkString(ZBoxSyncNetMsg)

    net.Receive(ZBoxClientReadyNetMsg, function(_, client)
        for pluginId, plugin in pairs(ZBox.Plugins) do 
            net.Start(ZBoxSyncNetMsg)
                net.WriteString(pluginId)
                net.WriteString(plugin.Name)
            net.Send(client)
        end
    end)

else

    hook.Add("InitPostEntity", "ZBoxClientSync", function()
        net.Start(ZBoxClientReadyNetMsg)
        net.SendToServer()
    end)

    net.Receive(ZBoxSyncNetMsg, function()
        local pluginId = net.ReadString()
        local pluginName = net.ReadString()

        local plugin = { Name = pluginName }
        ZBox.Plugins[pluginId] = plugin
    end)

end