local base=arg and arg[1] or "."
local S={}
assert(loadfile(base.."/Migration.lua"))("Gankmark",S)
local checks=0
local function check(ok,message) assert(ok,message);checks=checks+1 end
local resolve=S.Migration.Resolve
local old={schema=11,notes={["Опасный Игрок"]="Первая строка\nВторая строка"},
    relations={people={["Опасный Игрок"]={favorite=true,deaths={{victim="Мой Персонаж",at=1795600000}}}}},
    recollections={entries={[3]={text="Личное воспоминание"}}},
    plateBackup={nameplateMaxDistance={before="45",applied="60"}},retention=60}
local result,why=resolve(nil,old,1)
check(why=="imported" and result~=old,"legacy data imported once into an independent table")
check(result.notes["Опасный Игрок"]==old.notes["Опасный Игрок"],"Unicode personal notes and paragraphs preserved")
check(result.relations.people["Опасный Игрок"].deaths[1].victim=="Мой Персонаж","death victim evidence preserved")
check(result.recollections.entries[3].text=="Личное воспоминание","sparse personal records preserved for sanitation")
check(result.retention==60 and result.schema==11,"settings preserved")
result.notes["Опасный Игрок"]="Changed"
result.plateBackup.nameplateMaxDistance.before="Changed"
check(old.notes["Опасный Игрок"]=="Первая строка\nВторая строка","legacy notes are a separate rollback copy")
check(old.plateBackup.nameplateMaxDistance.before=="45","nested setting backup cannot mutate legacy save")
local nextLoad,status=resolve(result,old,1)
check(nextLoad==result and status=="existing","later startup does not overwrite current data with old data")
local empty={}
check(resolve(empty,old,1)==empty,"an intentionally empty existing current database is respected")
local none,missing=resolve(nil,nil,nil)
check(none==nil and missing=="bridge_missing","missing bridge cannot create empty current data before importing legacy")
local new,kind=resolve(nil,nil,1)
check(type(new)=="table" and next(new)==nil and kind=="new","fresh installation with bridge starts normally")
local blocked,reason=resolve(nil,old,nil)
check(blocked==nil and reason=="legacy_runtime","running old addon without bridge prevents two gameplay runtimes")
blocked,reason=resolve({},old,nil)
check(blocked==nil and reason=="legacy_runtime","existing new database does not permit parallel old gameplay runtime")
blocked,reason=resolve(false,old,1)
check(blocked==nil and reason=="invalid_current","invalid current data is never silently replaced from older data")
local alias={};local shared={a=alias,b=alias};shared.self=shared
local safe=resolve(nil,shared,1)
check(safe~=shared and safe.self==safe and safe.a==safe.b and safe.a~=alias,"copy handles aliases and cycles without mutating source")
check(resolve({},nil,nil)~=nil,"verified existing database can run after migration helper removal")
print("PASS: "..checks.." assertions; migration is simulated, native client loading remains untested.")
