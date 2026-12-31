local H = dofile("spec/helpers.lua")

describe("the game's box about a button of its menu", function()
  local button
  local function load(opts)
    local ns = H.load(opts)
    button = _G.GFS_ChatGameMenuButton
    button._right, _G.UIParent._right = 30, 1300
    return ns
  end
  local function alert(system)
    _G.HelpTip:Show(_G.UIParent, { text = "Unspent", system = system or "MicroButtons" }, H.micro[1])
  end
  local function target() return (select(2, H.tip:GetPoint(1))) end
  local function gameArrow() return H.tip.Arrow._alpha ~= 0 end

  it("points at the ? while the row is away, whatever side the game then picks", function()
    load()
    alert()
    assert.are.same({ "LEFT", button, "RIGHT", 20, 0 }, { H.tip:GetPoint(1) })
    assert.is_false(gameArrow())
    H.tip:AnchorAndRotate(3)
    assert.are.equal(button, target())
  end)

  it("goes to the other side without room", function()
    load()
    button._right = 1290
    alert()
    assert.are.same({ "RIGHT", button, "LEFT", -20, 0 }, { H.tip:GetPoint(1) })
  end)

  it("points at its own button while the row is shown", function()
    load()
    alert()
    H.tip:AnchorAndRotate(3)
    button._scripts.OnClick()
    assert.are.same({ "BOTTOMRIGHT", H.micro[1], "TOP", 35, 20 }, { H.tip:GetPoint(1) })
    assert.is_true(gameArrow())
    button._scripts.OnClick()
    assert.are.equal(button, target())
  end)

  it("gives the box back as it was", function()
    load()
    alert()
    H.closeTip()
    assert.is_true(gameArrow())
    alert("Other")
    assert.are.equal(H.micro[1], target())
    assert.is_true(gameArrow())
  end)

  it("is left alone when the row is not put away", function()
    load({ db = { gameMenu = false } })
    alert()
    assert.are.equal(H.micro[1], target())
    assert.is_true(gameArrow())
  end)
end)
