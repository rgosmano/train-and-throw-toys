--!strict
-- Analytics: thin, pcall-wrapped AnalyticsService calls (never break gameplay if logging fails).
-- Onboarding funnel: 1 Joined, 2 FirstThrow, 3 FirstRep, 4 FirstToy, 5 ReachedZone2.
-- Economy: sources (sell, offline earnings) and sinks (toys, gym, pen). Custom: RareCatch, ZoneReached.
local AnalyticsService = game:GetService("AnalyticsService")

local Analytics = {}

function Analytics.onboarding(p: Player, step: number, name: string)
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(p, step, name)
	end)
end

function Analytics.source(p: Player, amount: number, balance: number, transaction: string, sku: string)
	pcall(function()
		AnalyticsService:LogEconomyEvent(p, Enum.AnalyticsEconomyFlowType.Source, "Cash", math.floor(amount), math.floor(balance), transaction, sku)
	end)
end

function Analytics.sink(p: Player, amount: number, balance: number, sku: string)
	pcall(function()
		AnalyticsService:LogEconomyEvent(p, Enum.AnalyticsEconomyFlowType.Sink, "Cash", math.floor(amount), math.floor(balance), Enum.AnalyticsEconomyTransactionType.Shop.Name, sku)
	end)
end

function Analytics.custom(p: Player, name: string, value: number?, fields: { [string]: any }?)
	pcall(function()
		AnalyticsService:LogCustomEvent(p, name, value or 1, fields)
	end)
end

function Analytics.init() end
function Analytics.start() end

return Analytics
