-- Opretter NPWD's tabeller (sikkert at køre igen: alle er "CREATE TABLE IF NOT EXISTS").
-- Bruger oxmysql og serverens egen mysql_connection_string, så adgangskoden aldrig står her.
CreateThread(function()
    while GetResourceState('oxmysql') ~= 'started' do Wait(200) end
    local sql = LoadResourceFile(GetCurrentResourceName(), 'npwd_tables.sql')
    if not sql then print('^1[rpr_npwd] npwd_tables.sql mangler^0') return end
    local n, failed = 0, 0
    for stmt in sql:gmatch('([^;]+);') do
        stmt = stmt:gsub('^%s+', ''):gsub('%s+$', '')
        if stmt ~= '' then
            local p = promise.new()
            local ok, err = pcall(function()
                exports.oxmysql:query(stmt, {}, function(result) p:resolve(result ~= nil) end)
            end)
            if not ok then p:resolve(false) print(('^1[rpr_npwd] SQL-fejl: %s^0'):format(tostring(err))) end
            if Citizen.Await(p) then n = n + 1 else failed = failed + 1 end
        end
    end
    print(('[rpr_npwd] NPWD-tabeller tjekket: %d ok, %d fejl'):format(n, failed))
end)
