--[[
    Signal.luau
    Минимальная реализация сигналов для клиентского стора и UI.
    Без сторонних зависимостей, безопасно отключается.
--]]

local Signal = {}
Signal.__index = Signal

function Signal.new()
    local self = setmetatable({
        _handlers = {},
    }, Signal)
    return self
end

function Signal:Connect(handler)
    assert(type(handler) == "function", "Signal:Connect ожидает функцию")

    local connection = {
        _signal = self,
        _handler = handler,
        Connected = true,
    }

    function connection:Disconnect()
        if not self.Connected then
            return
        end
        self.Connected = false
        local handlers = self._signal._handlers
        for index, current in ipairs(handlers) do
            if current == self then
                table.remove(handlers, index)
                break
            end
        end
    end

    table.insert(self._handlers, connection)
    return connection
end

function Signal:Fire(...)
    local snapshot = table.clone(self._handlers)
    for _, connection in ipairs(snapshot) do
        if connection.Connected then
            local ok, errorMessage = pcall(connection._handler, ...)
            if not ok then
                warn("[Signal] обработчик упал: " .. tostring(errorMessage))
            end
        end
    end
end

function Signal:DisconnectAll()
    for _, connection in ipairs(self._handlers) do
        connection.Connected = false
    end
    table.clear(self._handlers)
end

return Signal
