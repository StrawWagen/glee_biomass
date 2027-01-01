-- the hardcore take on Biomass Hunt

local core = scripted_ents.GetStored( "biomass_core" )
if not core then return end

local set = {
    name = "biomass_glee_hardcore", -- unique name
}

if SERVER then
    local setSv = {
        prettyName = "IT FESTERS",
        description = "It's uncontainable, and you are helpless.\nThe shop is CLOSED to the living.",
        maxSpawnCount = "biomass_glee",
        chanceToBeVotable = 0.5,

        resourcesAdded = { "3863265949" },

        importedMiserySpawns = {
            { name = "biomass_glee" },
        },
    }
    table.Merge( set, setSv )

end

function set:Activate()
    local setHelpers = GAMEMODE.setHelpers
    setHelpers.makeHardcore( self )
    setHelpers.makeBiomassBoss( self )

end

-- put the spawnset IN the global table to be gobbled
table.insert( GLEE_SPAWNSETS, set )
