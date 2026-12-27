-- Used only by the fixed, read-only book. Louvre freezes component snapshots,
-- preserving identity for clean subtrees. Encode each changed tile separately
-- under the playground's normal node/depth/byte bounds. No string evaluation.
local previous = {}
local function packFrame(snapshot)
    local patch, size = {}, 0
    for index, child in ipairs(snapshot.root) do
        if child.id and child.id:sub(1,5)=="demo." and child~=previous[index] then
            local payload=json(child)
            size+=#payload
            assert(size<=1024*1024,"组件图录超出单帧上限")
            table.insert(patch,payload)
            previous[index]=child
        end
    end
    return '{"theme":'..json(snapshot.theme)..',"root":['..table.concat(patch,",")..']}'
end
