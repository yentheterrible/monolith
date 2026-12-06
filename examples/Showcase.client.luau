local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local Monolith = require(ReplicatedStorage:WaitForChild("Monolith"))
local Showcase = require(ReplicatedStorage:WaitForChild("MonolithShowcase"))
Showcase.Mount(Monolith, player:WaitForChild("PlayerGui"))
