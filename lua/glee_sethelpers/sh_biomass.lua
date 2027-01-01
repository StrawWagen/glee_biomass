
local setHelpers = ( GM or GAMEMODE ).setHelpers

-- everything here still loads if a biomass update renames something, that part just stops working
-- so when biomass updates, check the bar, the notices and the core's health

if CLIENT then
    -- waits for the gate, set helpers load before it
    hook.Add( "InitPostEntity", "glee_biomass_adminonlyicon", function()
        local icon = list.GetForEdit( "DesktopWindows" ).Biomass
        if not icon then return end

        GAMEMODE:DoGatedDesktopIcon( "Biomass", icon, function( me )
            return me:IsAdmin()

        end )
    end )
end

-- takes out one of biomass's own hud hooks, until the misery's over
local function muteBiomassHud( lifecycle, event )
    local id = "Biomass.Hud"
    local eventsHooks = hook.GetTable()[event]
    local func = eventsHooks and eventsHooks[id]
    if not func then return end

    hook.Remove( event, id )
    lifecycle:AddTeardown( function()
        hook.Add( event, id, func )

    end )
end

-- how close each has to be for biomass to draw its bar, from its drawCore
local biomassBarRanges = {
    biomass_core = 1150,
    biomass_heart = 1150 / 1.4,
}

-- lets biomass's own bar stand in for glee's boss bar while you're alive and near it
-- the dead, and anyone further away, get glee's
local function useBiomassBar( lifecycle )
    local biomassHud = GetConVar( "biomass_hud" )

    -- glee's bar hides by this, so there's never two at once
    local function biomassBarShows()
        if not biomassHud:GetBool() then return false end
        if LocalPlayer():Health() <= 0 then return false end

        local viewPos = EyePos()
        for class, range in pairs( biomassBarRanges ) do
            for _, ent in ipairs( ents.FindByClass( class ) ) do
                if viewPos:DistToSqr( ent:GetPos() ) < range^2 then return true end

            end
        end
        return false

    end

    lifecycle:Hook( "HUDShouldDraw", "glee_biomassBar", function( name )
        if name ~= "BiomassHUD" then return end -- all of biomass's hud, not only the bar
        if LocalPlayer():Health() > 0 then return end
        return false

    end )

    lifecycle:Hook( "glee_cl_hudshoulddraw", "glee_biomassBar", function( name )
        if name ~= "bossHealthBar" then return end
        if not biomassBarShows() then return end
        return false

    end )

    -- biomass doesn't tell glee where its bar is, the spectate box would draw over it
    lifecycle:Hook( "glee_cl_aliveordeadplyhud", "glee_biomassBar", function()
        if not biomassBarShows() then return end

        -- the size is from biomass's drawCore too
        local scaled = Biomass.UI.U
        local width = math.min( scaled( 640 ), ScrW() - scaled( 40 ) )
        local bottom = scaled( 8 ) + width * 3 / 16 -- its art is 16 by 3
        GAMEMODE:ImUsingHudSpace( "biomassBar", ( ScrW() - width ) / 2, 0, width, bottom )

    end )
end

-- every player after the first makes the core harder, joining mid round counts, leaving doesn't take it back
local extraHealthPerPlayer = 1000 -- on top of biomass's own, 2500 by default, and 875 more each time it grows a stage
local fastGrowthPerPlayer = 10 -- seconds it grows at full speed for, after it spawns
local fullSpeedBoost = 3 -- biomass ignores anything above this

local function extraPlayers( core )
    return math.max( ( core.glee_MostPlayers or 1 ) - 1, 0 )

end

-- makes a biomass_core work as a glee boss
-- its .spawns entry still needs isBoss = true
-- call from an sh_ spawnset's Activate
function setHelpers.makeBiomassBoss( lifecycle )
    if CLIENT then
        useBiomassBar( lifecycle )
        muteBiomassHud( lifecycle, "BiomassAbsorb" ) -- "You were consumed", the killfeed already said so
        muteBiomassHud( lifecycle, "BiomassNotice" ) -- biomass's notices go to glee's feed instead
        return

    end

    lifecycle:Timer( "glee_syncBiomassCores", 0.5, 0, function()
        for _, core in ipairs( ents.FindByClass( "biomass_core" ) ) do
            local state = core.BiomassState
            if not state then continue end

            core.glee_MostPlayers = math.max( core.glee_MostPlayers or 1, player.GetCount() )
            local extra = extraPlayers( core )

            -- the core tracks its own health, but glee reads the engine's
            local maxHealth = Biomass.CoreTop( state ) + extra * extraHealthPerPlayer
            local healthFraction = core:GetNW2Float( "Health01", 1 )
            core:SetMaxHealth( maxHealth )
            core:SetHealth( math.ceil( healthFraction * maxHealth ) )

            -- it's rooted, but the temporal inverter can still swap it out of its goo
            if core:GetPos() ~= state.pos then
                core:SetPos( state.pos )

            end

            -- held up rather than set once, biomass halves it every 25 seconds, and caps it at 4 whenever it eats
            if CurTime() - state.born < extra * fastGrowthPerPlayer then
                state.boost = math.max( state.boost, fullSpeedBoost )

            end
        end
    end )

    -- the core's the only hunter, so being chased by what it makes wouldn't raise bpm
    lifecycle:Hook( "OnEntityCreated", "glee_makeBiomassBoss", function( ent )
        timer.Simple( 0, function() -- hunters are only marked once they've spawned
            if not IsValid( ent ) or not ent:IsNextBot() then return end
            if ent.glee_IsAHunter then return end

            -- bpm only reads the nearest scary thing, a weak one would hide the core and lower it
            ent:SetNW2Bool( "glee_ScaryAsATerminator", true )
            table.insert( GAMEMODE.glee_OtherScaryThings, ent )
            ent:CallOnRemove( "glee_notScaryAnymore", function( removed )
                table.RemoveByValue( GAMEMODE.glee_OtherScaryThings, removed )

            end )
        end )
    end )

    -- biomass only has one health setting, and it's saved to disk, so the extra health is less damage instead
    lifecycle:Hook( "EntityTakeDamage", "glee_makeBiomassBoss", function( core, dmg )
        if core:GetClass() ~= "biomass_core" then return end

        local state = core.BiomassState
        if not state then return end

        local health = Biomass.CoreTop( state )
        dmg:ScaleDamage( health / ( health + extraPlayers( core ) * extraHealthPerPlayer ) )

    end )

    -- glee only lets everyone escape on OnNPCKilled, and biomass never runs it for the core
    lifecycle:Hook( "BiomassDefeated", "glee_makeBiomassBoss", function( core, attacker )
        if not IsValid( attacker ) then attacker = core end

        core:SetHealth( 0 )
        hook.Run( "OnNPCKilled", core, attacker, attacker )

    end )

    -- it only hides what it eats, so eaten hunters would still count as alive
    lifecycle:Hook( "BiomassConsumed", "glee_makeBiomassBoss", function( _, eaten )
        if not IsValid( eaten ) or not eaten.glee_IsAHunter then return end
        SafeRemoveEntity( eaten )

    end )
end
