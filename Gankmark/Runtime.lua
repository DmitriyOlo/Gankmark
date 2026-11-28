local _, S = ...
local L=S.L or function(text) return text end
local R={failures={},retryDelay=5,maxStages=32}
S.Runtime=R

-- Error boundaries retain the first useful failure, count repeats, and retry
-- at a bounded rate. No saved user data is discarded to recover a UI stage.
function R.Record(stage,problem)
    local now=S.Now()
    local entry=R.failures[stage]
    if not entry then
        local count=0;for _ in pairs(R.failures) do count=count+1 end
        if count>=R.maxStages then stage="other" end
        entry=R.failures[stage]
    end
    if not entry then
        entry={stage=stage,firstAt=now,count=0,
            message=S.CleanText(S.Text(problem) or L("Неизвестная ошибка"),700)}
        R.failures[stage]=entry
        S.Print(L("Ошибка модуля: ")..stage..L(". Подробности: /gankmark diagnose. Данные не сбрасывались."))
    end
    entry.count=entry.count+1;entry.lastAt=now;entry.retryAt=now+R.retryDelay
    entry.recovered=false
    return entry
end
function R.Call(stage,fn,...)
    local entry=R.failures[stage]
    if entry and not entry.recovered and S.Now()<entry.retryAt then return false,"retry_wait" end
    local ok,a,b,c,d=pcall(fn,...)
    if not ok then R.Record(stage,a);return false,a end
    if entry then entry.recovered=true;entry.recoveredAt=S.Now() end
    return true,a,b,c,d
end
function R.Report()
    local list={}
    for _,entry in pairs(R.failures) do list[#list+1]=entry end
    table.sort(list,function(a,b) return a.firstAt==b.firstAt and a.stage<b.stage or a.firstAt<b.firstAt end)
    local lines={}
    for _,entry in ipairs(list) do
        lines[#lines+1]=entry.stage.." / "..(entry.recovered and L("Восстановлен") or L("Ошибка"))
            .." / "..L("повторов: ")..entry.count.."\n"..entry.message
    end
    return #lines>0 and table.concat(lines,"\n\n") or L("Ошибок модулей не зарегистрировано.")
end
