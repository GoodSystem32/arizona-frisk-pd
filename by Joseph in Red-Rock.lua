-- Основная функция и стартовая инициализация
function main()
    -- Ждём, пока Samp станет доступен
    while not isSampAvailable() do wait(0) end

    -- Отображаем сообщение о запуске скрипта
    sampAddChatMessage('{00FF00}Скрипт успешно работает!', -1)

    -- Задаем имя автора с цветом
    local authorName = '{FF0000}Joseph '
    -- Выводим имя автора
    sampAddChatMessage('Автор: ' .. authorName, -1)

    -- Запускаем основной цикл обработки диалогов и автоматической отправки сообщений
    runScript()
end

-- Настройки для диалога
local settings = {
    dialog_id = 27831,        -- ID диалога обыска
    delay = 1500,             -- Задержка между сообщениями (мс)
    prefix = "/do  "          -- Префикс сообщения
}

local state = {
    items = {},
    current_item = 1,
    last_send = 0,
    is_active = false,
    last_message = nil        -- Для хранения последнего отправленного сообщения
}

-- Ждём, пока Samp станет доступен
function waitForSamp()
    while not isSampAvailable() do
        wait(100)
    end
end

-- Безопасная отправка сообщений (предотвращение дублей)
function safeSend(text)
    if state.last_message == text then
        return false -- пропускаем дубли
    end
    pcall(function()
        sampSendChat(text)
    end)
    state.last_message = text
    return true
end

-- Парсинг диалога для получения уникальных элементов
function parseDialog()
    if not sampIsDialogActive() then return false end
    if sampGetCurrentDialogId() ~= settings.dialog_id then return false end

    local success, text = pcall(sampGetDialogText)
    if not success then return false end

    state.items = {}
    local seen = {}
    for line in text:gmatch("[^\r\n]+") do
        line = line:gsub("^%s*(.-)%s*$", "%1")
        if line ~= "" and not line:match("Диалог обыска") then
            local key = line:lower()
            if not seen[key] then
                seen[key] = true
                table.insert(state.items, line)
            end
        end
    end
    return #state.items > 0
end

-- Отправка следующего элемента из списка
function sendNextItem()
    local current_time = os.time() * 1000
    if current_time - state.last_send < settings.delay then return end
    if state.current_item > #state.items then return end

    local full_message = settings.prefix .. state.items[state.current_item]
    if safeSend(full_message) then
        state.current_item = state.current_item + 1
        state.last_send = current_time
    end

    if state.current_item > #state.items then
        pcall(sampSendDialogResponse, settings.dialog_id, 0, -1, "")
        state.is_active = false
        state.last_message = nil
    end
end

-- Основной цикл обработки
function runScript()
    waitForSamp()
    while true do
        wait(0)
        -- Проверка и парсинг диалога
        if not state.is_active and sampIsDialogActive() then
            state.is_active = parseDialog()
            state.current_item = 1
            state.last_send = 0
            state.last_message = nil
        end

        -- Отправка сообщений, если активен диалог
        if state.is_active then
            sendNextItem()
        end
    end
end

-- Запуск основного скрипта
pcall(main)