
local core = scripted_ents.GetStored( "biomass_core" )
if not core then return end

local set = {
    name = "biomass_glee", -- unique name
}

if SERVER then
    local neverStale = GAMEMODE.setHelpers.postSpawnedNeverStale
    local onFloor = GAMEMODE.setHelpers.preSpawnedOnFloor

    local setSv = {
        prettyName = "Biomass Hunt",
        description = "It's uncontainable, kill it, before it's too late.",
        maxSpawnCount = 1,
        chanceToBeVotable = 5,

        resourcesAdded = { "3863265949" },

        spawns = {
            {
                name = "the_core",
                prettyName = "The Biomass",
                class = "biomass_core",
                spawnType = "hunter",
                scaryAsATerminator = true,
                difficultyCost = { 10 },
                isBoss = true,
                preferredEFlags = GAMEMODE.NavEFlags.LOCALE_DEEP_UNDERNOSKY, -- indoors
                preSpawnedFuncs = { onFloor },
                postSpawnedFuncs = { neverStale },
            },
        },
    }
    table.Merge( set, setSv )

end

function set:Activate()
    GAMEMODE.setHelpers.makeBiomassBoss( self )

end

-- put the spawnset IN the global table to be gobbled
table.insert( GLEE_SPAWNSETS, set )
