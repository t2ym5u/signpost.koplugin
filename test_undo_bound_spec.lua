-- The undo stack is saved with the game: it keeps the last 200 moves, and a
-- save from before the bound (with a longer stack) loads with its most
-- recent 200.
local DIR = debug.getinfo(1, "S").source:sub(2):match("(.*[/\\])") or "./"

package.preload["gettext"] = function()
    return setmetatable({}, { __call = function(_, s) return s end })
end
package.path = DIR .. "common/?.lua;" .. DIR .. "?.lua;" .. package.path

describe("undo stack bound", function()
    local Board

    setup(function()
        Board = dofile(DIR .. "board.lua")
    end)

    local function newBoard()
        math.randomseed(42)
        local b = Board:new({ n = 5, difficulty = "easy" })
        b:generate()
        return b
    end

    it("keeps the most recent 200 moves", function()
        local b = newBoard()
        b.undo:clear()
        for i = 1, 250 do b.undo:push({ marker = i }) end
        assert.are.equal(200, b.undo:size())
        assert.are.equal(250, b.undo:peek().marker)
        assert.are.equal(51, b.undo:serialize()[1].marker)
    end)

    it("loads an older save with a longer stack, trimmed to its last 200", function()
        local data = newBoard():serialize()
        local long = {}
        for i = 1, 250 do long[i] = { marker = i } end
        data.undo = long
        local b = Board:new({ n = 5, difficulty = "easy" })
        assert.is_true(b:load(data))
        assert.are.equal(200, b.undo:size())
        assert.are.equal(250, b.undo:peek().marker)
        assert.are.equal(51, b.undo:serialize()[1].marker)
        -- Still bounded after the load.
        b.undo:push({ marker = 251 })
        assert.are.equal(200, b.undo:size())
    end)

    it("loads a short stack unchanged", function()
        local data = newBoard():serialize()
        data.undo = { { marker = 1 }, { marker = 2 } }
        local b = Board:new({ n = 5, difficulty = "easy" })
        assert.is_true(b:load(data))
        assert.are.equal(2, b.undo:size())
        assert.are.equal(2, b.undo:peek().marker)
    end)
end)
