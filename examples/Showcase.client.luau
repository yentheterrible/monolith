local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local Monolith = require(ReplicatedStorage:WaitForChild("Monolith"))
local Applications = require(ReplicatedStorage:WaitForChild("MonolithApplications"))
Applications.Hub(Monolith, player:WaitForChild("PlayerGui"), {})
