-- Three sectors on the ordered lap gates. Each session gets its own benchmarks.
local Splits={}
function Splits.new(lap)
    local size=lap.gateCount
    return {cuts={math.floor(size/3+.5),math.floor(2*size/3+.5),size},
        sector=1,completed={},best={},mark=0}
end
function Splits.advance(t,gate,time,valid)
    local i=t.sector
    if gate~=t.cuts[i] then return end
    local duration=time-t.mark
    t.mark=time
    local entry={time=duration,valid=valid}
    if valid and t.best[i] then entry.delta=duration-t.best[i] end
    t.completed[i]=entry
    if i==3 then
        if valid then
            for j,split in ipairs(t.completed) do
                t.best[j]=math.min(t.best[j] or math.huge,split.time)
            end
        end
        t.sector,t.mark=1,0
    else
        if i==1 then t.completed={entry} end
        t.sector=i+1
    end
end
return Splits
