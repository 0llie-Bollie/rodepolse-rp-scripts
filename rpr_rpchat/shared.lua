-- Fælles tekstrensning. Bruges af server.lua (og af Claudes lokale test uden for serveren).
RPChat = RPChat or {}

-- Tæller og afkorter efter UTF-8-tegn, så æ, ø og å aldrig bliver klippet over.
function RPChat.utf8sub(s, maxChars)
    local ok, len = pcall(utf8.len, s)
    if not ok or not len then
        -- ugyldig UTF-8: fjern bytes over 127, så teksten stadig kan vises
        s = s:gsub('[\128-\255]', '')
        return s:sub(1, maxChars)
    end
    if len <= maxChars then return s end
    local cut = utf8.offset(s, maxChars + 1)
    return s:sub(1, cut - 1)
end

function RPChat.clean(text, maxChars)
    text = tostring(text or '')
    text = text:gsub('%c', ' ')
    text = text:gsub('~.-~', '')      -- GTA-farvekoder (~r~ osv.)
    text = text:gsub('%^%d', '')      -- chat-farvekoder (^1 osv.)
    text = text:gsub('[<>]', '')      -- ingen HTML i chatten
    text = text:gsub('%s+', ' ')
    text = text:gsub('^%s+', ''):gsub('%s+$', '')
    return RPChat.utf8sub(text, maxChars or 120)
end
