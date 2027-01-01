-- IT FESTERS, fought as a squad of rebels

local core = scripted_ents.GetStored( "biomass_core" )
if not core then return end

local set = {
    name = "biomass_glee_hardcore_rebels", -- unique name
}

if SERVER then
    local setSv = {
        prettyName = "ROTTEN HEART",
        description = "You all fled here, it's followed you.\nYou're the last ones left.\nBURN IT DOWN BEFORE IT GROWS",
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

    if CLIENT then return end

    setHelpers.setBaseRole( self, "rebel" )

end

-- put the spawnset IN the global table to be gobbled
table.insert( GLEE_SPAWNSETS, set )
