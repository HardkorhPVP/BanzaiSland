-- BanzaiSland offline test runner (LuaJIT = Lua 5.1, as the game).
--   luajit tests/run.lua <addonDir> <tocFile> <flavor retail|forever> <island 0|1> <testFile> [testFile...]
-- Loads the client stand-in, then the addon's files in TOC order with the same `...` the client passes
-- (addon name, private table), then runs each test file in that state. Exit code 1 on any failure.
local addonDir, tocFile, flavor, islandPresent = arg[1], arg[2], arg[3] or "retail", arg[4] == "1"
local testFiles = {}
for i = 5, #arg do testFiles[#testFiles + 1] = arg[i] end
assert(addonDir and tocFile, "usage: luajit tests/run.lua <addonDir> <tocFile> <flavor> <island 0|1> <tests...>")

local here = debug.getinfo(1, "S").source:sub(2):gsub("[^/\\]+$", "")
local WOW = dofile(here .. "wow.lua")
WOW.SetFlavor(flavor)
local tocVersion = "0.0.0"
for line in io.lines(tocFile) do local v = line:match("^## Version:%s*(%S+)") if v then tocVersion = v end end
WOW.addons.BanzaiSland = { loaded = true, enabled = 2, meta = { Version = tocVersion, Title = "BanzaiSland" } }
if islandPresent then WOW.addons.Island = { loaded = false, enabled = 2, meta = { Version = "3.7.0" } } end

-- ---------------------------------------------------------------- assertions
local T = { passed = 0, failed = 0, log = {} }
_G.T = T
local function record(ok, msg)
    if ok then T.passed = T.passed + 1 else T.failed = T.failed + 1 T.log[#T.log + 1] = "FAIL " .. tostring(msg) end
    return ok
end
function T.ok(v, msg) return record(v and true or false, msg or "expected truthy") end
function T.eq(a, b, msg) return record(a == b, (msg or "equal") .. string.format(" (got %s, want %s)", tostring(a), tostring(b))) end
function T.ne(a, b, msg) return record(a ~= b, (msg or "not equal") .. string.format(" (both %s)", tostring(a))) end
function T.near(a, b, eps, msg) return record(type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (eps or 0.001), (msg or "near") .. string.format(" (got %s, want %s)", tostring(a), tostring(b))) end
function T.match(s, pattern, msg) return record(type(s) == "string" and s:find(pattern) ~= nil, (msg or "match") .. string.format(" (%q !~ %q)", tostring(s), pattern)) end
function T.nomatch(s, pattern, msg) return record(not (type(s) == "string" and s:find(pattern)), (msg or "no match") .. string.format(" (%q ~ %q)", tostring(s), pattern)) end
function T.errors(fn, msg) local ok = pcall(fn) return record(not ok, msg or "expected an error") end
function T.noerror(fn, msg) local ok, err = pcall(fn) return record(ok, (msg or "expected no error") .. (ok and "" or (": " .. tostring(err)))) end
function T.note(msg) T.log[#T.log + 1] = "note " .. tostring(msg) end

-- ---------------------------------------------------------------- load the addon as the client does
local ns = {}
_G.BANZAI_NS = ns
local ADDON = "BanzaiSland"
local files = {}
for line in io.lines(tocFile) do
    line = line:gsub("\r$", "")
    if line ~= "" and not line:match("^##") then files[#files + 1] = line end
end
T.files = files
T.addonDir, T.flavor = addonDir, flavor
for _, rel in ipairs(files) do
    local path = addonDir .. "/" .. rel:gsub("\\", "/")
    local chunk, err = loadfile(path)
    if not chunk then
        io.stderr:write("LOAD ERROR " .. rel .. ": " .. tostring(err) .. "\n")
        os.exit(2)
    end
    local ok, runErr = xpcall(function() chunk(ADDON, ns) end, debug.traceback)
    if not ok then
        io.stderr:write("RUNTIME ERROR in " .. rel .. ": " .. tostring(runErr) .. "\n")
        os.exit(2)
    end
end

-- ---------------------------------------------------------------- the tests
for _, file in ipairs(testFiles) do
    local chunk, err = loadfile(file)
    if not chunk then io.stderr:write("TEST LOAD ERROR " .. file .. ": " .. tostring(err) .. "\n") os.exit(2) end
    local ok, runErr = xpcall(function() chunk(ns, WOW, T) end, debug.traceback)
    if not ok then record(false, file .. " crashed: " .. tostring(runErr)) end
end

for _, line in ipairs(T.log) do io.stdout:write(line, "\n") end
io.stdout:write(string.format("%s: %d passed, %d failed (%s, island %s)\n", table.concat(testFiles, ","):gsub("[^,]*[/\\]", ""), T.passed, T.failed, flavor, islandPresent and "present" or "absent"))
local unknown = {}
for k, n in pairs(WOW.unknownMethods) do unknown[#unknown + 1] = k .. "x" .. n end
table.sort(unknown)
if #unknown > 0 and os.getenv("BSL_VERBOSE") then io.stdout:write("unknown widget methods: " .. table.concat(unknown, " ") .. "\n") end
os.exit(T.failed > 0 and 1 or 0)
