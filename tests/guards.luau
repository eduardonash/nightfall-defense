local G=require("../src/Guards")
local ids={"top","second","third"}
local function yes()return true end
local p={left=1,center=0,right=2}
local id,lane=G.choose(ids,{},2,p,yes)
assert(id=="top" and lane=="right")
local posts={top={lane="right"}}
id,lane=G.choose(ids,posts,2,p,yes)
assert(id=="second" and lane=="left")
posts.second={lane="left"}
assert(not G.choose(ids,posts,2,p,yes))
id,lane=G.choose(ids,posts,3,p,yes)
assert(id=="third" and lane=="center")
assert(not G.choose(ids,posts,3,p,function()return false end))
