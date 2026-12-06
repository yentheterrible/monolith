return function()
    local target = Instance.new("ScreenGui")
    require(game.ReplicatedStorage.RuntimeStory)(target)
    assert(target:FindFirstChild("SourceAndBundlePassed"), "Runtime assertions did not finish")
    target:Destroy()
    print("SourceAndBundlePassed")
end
