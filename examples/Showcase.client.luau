local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local Monolith = require(ReplicatedStorage:WaitForChild("Monolith"))
local Applications = require(ReplicatedStorage:WaitForChild("MonolithApplications"))
Applications.Relay(Monolith, player:WaitForChild("PlayerGui"))
