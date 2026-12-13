-- 1.1.0: with the original Island enabled (run with island=1) BanzaiSland stays off as before, publishes no
-- running-copy marker and never shows the BANZAI UI notice.
local ns, WOW, T = ...
T.eq(ns.Blocked, "island", "blocked by the Island guard")
T.eq(ns.Bundle, nil, "the bundle module did not load")
T.eq(rawget(_G, "BanzaiSlandLoaded"), nil, "no running-copy marker while blocked")
T.eq(rawget(_G, "BanzaiSlandAPI"), nil, "no public API while blocked")
WOW.Login()
WOW.Step(1, 10)
T.eq(WOW.Frame("BanzaiSlandBundleNotice"), nil, "no notice while blocked")
T.eq(rawget(_G, "BanzaiSlandDB"), nil, "no saved variables written while blocked")
T.eq(#WOW.PrintsMatching("cannot run beside it"), 1, "the Island warning is printed once")
T.eq(#WOW.PrintsMatching("Another copy of BanzaiSland"), 0, "no duplicate warning")
