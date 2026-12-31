// LEVE ZOMBIES - mod menu para Call of Duty: Black Ops 2 (Zombies, Xbox 360 RGH/JTAG)
// Substitui maps/mp/gametypes_zm/_clientids.gsc e mantem a funcao original dele.
// Textos sem acento de proposito: a fonte do jogo pode nao desenhar acentos de script.
#include common_scripts\utility;
#include maps\mp\_utility;
#include maps\mp\zombies\_zm_utility;

init()
{
    level.clientid = 0;
    level thread onplayerconnect();

    precacheshader( "white" );
    level.lz = spawnstruct();
    level.lz.ready = 0;
    level.lz.seen = [];
    level.lz.seen_n = 0;
    level.lz.anchor = newhudelem();
    level.lz.anchor.alpha = 0;
    level.lz.anchor settext( "LZ" );
    lz_build_options();
    lz_load();
    level thread lz_start();
}

onplayerconnect()
{
    for (;;)
    {
        level waittill( "connecting", player );
        player.clientid = level.clientid;
        level.clientid++;
        player thread lz_player_init();
    }
}

// ---------------------------------------------------------------- opcoes

lz_opt( id, label, vals, normal, texts )
{
    o = spawnstruct();
    o.id = id;
    o.label = label;
    o.vals = vals;
    o.texts = texts;
    o.normal = 0;

    for ( i = 0; i < vals.size; i++ )
    {
        if ( vals[i] == normal )
            o.normal = i;
    }

    o.idx = o.normal;
    level.lz.opt[id] = o;
    level.lz.order[level.lz.order.size] = id;
}

lz_toggle( id, label )
{
    lz_opt( id, label, lz_list( "0 1" ), 0, strtok( "NAO SIM", " " ) );
}

lz_list( str )
{
    parts = strtok( str, " " );
    out = [];

    for ( i = 0; i < parts.size; i++ )
        out[i] = int( parts[i] );

    return out;
}

lz_build_options()
{
    level.lz.opt = [];
    level.lz.order = [];
    // jogador
    lz_toggle( "god", "Imortal" );
    lz_toggle( "save", "Me salva da morte" );
    lz_opt( "hp", "Vida maxima (0 = normal)", lz_list( "0 100 150 200 250 300 400 600 1000" ), 0 );
    lz_opt( "taken", "Dano que eu levo (%)", lz_list( "0 10 25 50 75 100 150 200" ), 100 );
    lz_opt( "regen", "Regeneracao de vida", lz_list( "0 1 2" ), 0, strtok( "NORMAL RAPIDA INSTANTANEA", " " ) );
    lz_opt( "speed", "Velocidade (%)", lz_list( "50 75 90 100 110 125 150 175 200 250 300" ), 100 );
    lz_opt( "jump", "Pulo (39 = normal)", lz_list( "39 60 80 100 150 200 300 500" ), 39 );
    lz_opt( "grav", "Gravidade (800 = normal)", lz_list( "200 300 400 600 800 1000" ), 800 );
    lz_toggle( "sprint", "Corrida sem cansar" );
    lz_toggle( "nofall", "Sem dano de queda" );
    lz_toggle( "ignore", "Zumbis me ignoram" );
    lz_toggle( "third", "Terceira pessoa" );
    lz_opt( "fov", "Campo de visao", lz_list( "65 70 75 80 85 90" ), 65 );
    // armas
    lz_opt( "dmg", "Dano das armas (%)", lz_list( "25 50 75 100 125 150 200 300 500 1000" ), 100 );
    lz_opt( "melee", "Dano da faca (%)", lz_list( "50 100 200 300 500 1000" ), 100 );
    lz_opt( "head", "Bonus na cabeca (%)", lz_list( "100 150 200 300 500" ), 100 );
    lz_toggle( "onehit", "Matar com 1 tiro" );
    lz_opt( "ammo", "Municao infinita", lz_list( "0 1 2" ), 0, strtok( "NAO,RESERVA,SEM RECARREGAR", "," ) );
    // dinheiro
    lz_opt( "points", "Pontos que eu ganho (%)", lz_list( "25 50 100 150 200 300 500 1000" ), 100 );
    lz_toggle( "money", "Dinheiro infinito" );
    // perks
    lz_toggle( "allperks", "Sempre com todos os perks" );
    lz_toggle( "keep", "Nao perder perks ao cair" );
    lz_opt( "plimit", "Limite de perks", lz_list( "1 2 3 4 5 6 9" ), 4 );
    lz_opt( "cola", "Speed Cola", lz_list( "0 1 2" ), 0, strtok( "NORMAL,RAPIDA,TURBO", "," ) );
    lz_opt( "dtap", "Double Tap", lz_list( "0 1 2" ), 0, strtok( "NORMAL,RAPIDO,TURBO", "," ) );
    // zumbis
    lz_opt( "zhp", "Vida dos zumbis (%)", lz_list( "10 25 50 75 100 150 200 300" ), 100 );
    lz_opt( "zspeed", "Velocidade dos zumbis", lz_list( "0 1 2 3" ), 0, strtok( "NORMAL,ANDANDO,TROTANDO,CORRENDO", "," ) );
    lz_opt( "zqty", "Zumbis por round (%)", lz_list( "25 50 75 100 150 200 300" ), 100 );
    lz_toggle( "freeze", "Congelar zumbis" );
    lz_toggle( "counter", "Mostrar zumbis restantes" );
    // mapa
    lz_toggle( "nodenizen", "Tirar bichos da nevoa" );
    lz_toggle( "nofog", "Tirar nevoa" );
    lz_opt( "box", "Preco da caixa", lz_list( "0 10 500 950 2000" ), 950 );
    lz_toggle( "boxstay", "Caixa nunca muda de lugar" );
    lz_opt( "bus", "Chamar onibus (vezes)", lz_list( "0 1 2 3 5 99" ), 2 );
    lz_opt( "drops", "Power-ups por round", lz_list( "0 4 10 20" ), 4 );
    lz_opt( "time", "Velocidade do jogo (%)", lz_list( "50 75 100 125 150 200" ), 100 );
    lz_toggle( "aura", "Aura das classes" );
    lz_opt( "who", "Aplicar em", lz_list( "0 1" ), 1, strtok( "SO EU,TODOS", "," ) );

    // ja comeca sem os bichos e sem a nevoa
    lz_put( "nodenizen", 1 );
    lz_put( "nofog", 1 );
    level.lz.opt["aura"].normal = 1;
    lz_put( "aura", 1 );
    lz_build_shop();
}

lz_v( id )
{
    o = level.lz.opt[id];
    return o.vals[o.idx];
}

lz_put( id, value )
{
    o = level.lz.opt[id];

    for ( i = 0; i < o.vals.size; i++ )
    {
        if ( o.vals[i] == value )
            o.idx = i;
    }
}

lz_reset()
{
    for ( i = 0; i < level.lz.order.size; i++ )
    {
        o = level.lz.opt[level.lz.order[i]];
        o.idx = o.normal;
    }
}

// as escolhas ficam guardadas entre partidas ate desligar ou fechar o jogo
lz_save()
{
    s = "v3";

    for ( i = 0; i < level.lz.order.size; i++ )
        s = s + "," + level.lz.opt[level.lz.order[i]].idx;

    setdvar( "lz_cfg", s );
}

lz_load()
{
    s = getdvar( #"lz_cfg" );

    if ( !isdefined( s ) || s == "" )
        return;

    parts = strtok( s, "," );

    if ( parts[0] != "v3" || parts.size != level.lz.order.size + 1 )
        return;

    for ( i = 0; i < level.lz.order.size; i++ )
    {
        o = level.lz.opt[level.lz.order[i]];
        n = int( parts[i + 1] );

        if ( n >= 0 && n < o.vals.size )
            o.idx = n;
    }
}

lz_profile( n )
{
    who = lz_v( "who" );
    lz_reset();
    lz_put( "who", who );

    if ( n > 0 )
    {
        lz_put( "nodenizen", 1 );
        lz_put( "nofog", 1 );
        lz_put( "plimit", 9 );
        lz_put( "sprint", 1 );
        lz_put( "nofall", 1 );
        lz_put( "counter", 1 );
    }

    if ( n == 1 )
    {
        lz_put( "hp", 200 );
        lz_put( "taken", 50 );
        lz_put( "dmg", 150 );
        lz_put( "points", 200 );
        lz_put( "speed", 110 );
        lz_put( "keep", 1 );
        lz_put( "drops", 10 );
    }

    if ( n == 2 )
    {
        lz_put( "save", 1 );
        lz_put( "hp", 400 );
        lz_put( "taken", 25 );
        lz_put( "regen", 1 );
        lz_put( "dmg", 300 );
        lz_put( "melee", 500 );
        lz_put( "head", 200 );
        lz_put( "points", 300 );
        lz_put( "speed", 125 );
        lz_put( "jump", 80 );
        lz_put( "ammo", 1 );
        lz_put( "keep", 1 );
        lz_put( "cola", 1 );
        lz_put( "drops", 10 );
        lz_put( "box", 10 );
    }

    if ( n == 3 )
    {
        lz_put( "god", 1 );
        lz_put( "onehit", 1 );
        lz_put( "ammo", 2 );
        lz_put( "money", 1 );
        lz_put( "allperks", 1 );
        lz_put( "speed", 150 );
        lz_put( "jump", 150 );
        lz_put( "box", 0 );
        lz_put( "boxstay", 1 );
    }

    lz_changed();
}

// ---------------------------------------------------------------- inicio

lz_start()
{
    level endon( "end_game" );

    while ( !isdefined( level.zombie_vars ) || !isdefined( level.zombie_vars["zombie_health_start"] ) || !isdefined( level.flag ) || !isdefined( level.flag["initial_blackscreen_passed"] ) )
        wait 0.1;

    lz = level.lz;
    lz.hp_start = level.zombie_vars["zombie_health_start"];
    lz.hp_inc = level.zombie_vars["zombie_health_increase"];
    lz.max_func = level.max_zombie_func;
    level.max_zombie_func = ::lz_max_zombies;
    lz_apply_world();

    if ( !flag( "initial_blackscreen_passed" ) )
        flag_wait( "initial_blackscreen_passed" );

    // os mapas trocam estas funcoes no comeco, por isso o mod entra depois deles
    wait 1;
    lz.player_damage = level.callbackplayerdamage;
    level.callbackplayerdamage = ::lz_player_damage;
    lz.actor_damage = level.callbackactordamage;
    level.callbackactordamage = ::lz_actor_damage;
    maps\mp\zombies\_zm_spawner::register_zombie_death_event_callback( ::lz_on_kill );
    lz.point_func = level._game_module_point_adjustment;
    level._game_module_point_adjustment = ::lz_points;
    lz.area_func = level.player_out_of_playable_area_monitor_callback;
    level.player_out_of_playable_area_monitor_callback = ::lz_area_check;
    lz.regen_delay = level.playerhealth_regularregendelay;
    lz.regen_long = level.longregentime;
    lz.drop_max = level.zombie_vars["zombie_powerup_drop_max_per_round"];
    lz.drop_inc = level.zombie_vars["zombie_powerup_drop_increment"];
    lz_build_menus();
    lz.ready = 1;
    lz_apply_world();
    level thread lz_world_loop();
}

lz_changed()
{
    lz_save();
    lz_apply_world();
}

// o que vale para o mapa inteiro; so mexe no que saiu do valor original
lz_apply_world()
{
    lz = level.lz;

    level.zombie_vars["zombie_health_start"] = lz_max( 1, int( lz.hp_start * lz_v( "zhp" ) / 100 ) );
    level.zombie_vars["zombie_health_increase"] = lz_max( 1, int( lz.hp_inc * lz_v( "zhp" ) / 100 ) );
    setdvar( "scr_screecher_ignore_player", lz_v( "nodenizen" ) );

    if ( !lz.ready )
        return;

    if ( lz_edge( "zhp" ) )
        maps\mp\zombies\_zm::ai_calculate_health( level.round_number );

    if ( lz_edge( "grav" ) )
        setdvar( "bg_gravity", lz_v( "grav" ) );

    if ( lz_edge( "freeze" ) )
        setdvar( "g_ai", 1 - lz_v( "freeze" ) );

    if ( lz_edge( "boxstay" ) )
        setdvar( "magic_chest_movable", 1 - lz_v( "boxstay" ) );

    if ( lz_edge( "cola" ) )
        setdvar( "perk_weapReloadMultiplier", lz_pick( lz_v( "cola" ), "0.5", "0.3", "0.1" ) );

    if ( lz_edge( "dtap" ) )
        setdvar( "perk_weapRateMultiplier", lz_pick( lz_v( "dtap" ), "0.75", "0.5", "0.3" ) );

    if ( lz_edge( "plimit" ) )
        level.perk_purchase_limit = lz_v( "plimit" );

    if ( lz_edge( "time" ) )
    {
        if ( !isdefined( lz.timescale ) )
            lz.timescale = 1;

        t = lz_v( "time" ) / 100;
        setslowmotion( lz.timescale, t, 0.1 );
        lz.timescale = t;
    }

    if ( lz_edge( "box" ) && isdefined( level.chests ) )
    {
        foreach ( chest in level.chests )
        {
            chest.zombie_cost = lz_v( "box" );
            chest.old_cost = lz_v( "box" );
        }
    }

    if ( lz_edge( "drops" ) )
    {
        level.zombie_vars["zombie_powerup_drop_max_per_round"] = lz_v( "drops" );

        if ( lz_v( "drops" ) > 4 )
            level.zombie_vars["zombie_powerup_drop_increment"] = 500;
        else
            level.zombie_vars["zombie_powerup_drop_increment"] = lz.drop_inc;
    }

    if ( lz_edge( "regen" ) )
    {
        level.playerhealth_regularregendelay = lz_pick( lz_v( "regen" ), lz.regen_delay, 1000, 100 );
        level.longregentime = lz_pick( lz_v( "regen" ), lz.regen_long, 1500, 100 );
    }
}

// 1 quando a opcao mudou desde a ultima vez que foi aplicada
lz_edge( id )
{
    o = level.lz.opt[id];

    if ( !isdefined( o.applied ) )
        o.applied = o.normal;

    if ( o.applied == o.idx )
        return 0;

    o.applied = o.idx;
    return 1;
}

lz_pick( n, a, b, c )
{
    if ( n == 1 )
        return b;

    if ( n == 2 )
        return c;

    return a;
}

lz_max( a, b )
{
    if ( a > b )
        return a;

    return b;
}

lz_on( player )
{
    if ( !level.lz.ready )
        return 0;

    if ( lz_v( "who" ) )
        return 1;

    return player ishost();
}

lz_targets()
{
    out = [];
    players = get_players();

    foreach ( p in players )
    {
        if ( lz_on( p ) )
            out[out.size] = p;
    }

    return out;
}

// ---------------------------------------------------------------- dano e pontos

lz_player_damage( einflictor, eattacker, idamage, idflags, smeansofdeath, sweapon, vpoint, vdir, shitloc, psoffsettime, boneindex )
{
    scale = 100;
    from_zombie = 0;
    old_melee = undefined;

    if ( isdefined( eattacker ) && isdefined( eattacker.lz_owner ) )
        return;

    if ( isdefined( self.lz_pact_until ) && gettime() < self.lz_pact_until )
        return;

    // zumbi comum: o jogo ignora idamage e usa meleedamage
    from_zombie = isdefined( eattacker ) && isdefined( eattacker.is_zombie ) && eattacker.is_zombie && !isdefined( eattacker.custom_damage_func );
    hit = idamage;

    if ( from_zombie )
    {
        old_melee = eattacker.meleedamage;
        hit = 50;

        if ( isdefined( old_melee ) )
            hit = old_melee;
    }

    if ( lz_on( self ) )
    {
        if ( isdefined( self.lz_open ) && self.lz_open )
            return;

        if ( lz_v( "god" ) || isdefined( self.lz_fly ) )
            return;

        if ( isdefined( self.lz_safe_until ) && gettime() < self.lz_safe_until )
            return;

        if ( smeansofdeath == "MOD_FALLING" && ( lz_v( "nofall" ) || lz_v( "jump" ) > 39 ) )
            return;

        scale = lz_v( "taken" );

        if ( scale == 0 )
            return;

        hit = lz_max( 1, int( hit * scale / 100 ) );

        if ( lz_v( "save" ) && hit >= self.health && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand() )
        {
            self.health = self.maxhealth;
            self.lz_safe_until = gettime() + 3000;
            self iprintlnbold( "^2Voce foi salvo!" );
            return;
        }

        if ( from_zombie )
            eattacker.meleedamage = hit;
        else
            idamage = hit;
    }

    if ( hit >= self.health && self lz_pact() )
    {
        if ( from_zombie )
            eattacker.meleedamage = old_melee;

        return;
    }

    self [[ level.lz.player_damage ]]( einflictor, eattacker, idamage, idflags, smeansofdeath, sweapon, vpoint, vdir, shitloc, psoffsettime, boneindex );

    if ( from_zombie && isdefined( eattacker ) )
        eattacker.meleedamage = old_melee;
}

lz_actor_damage( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, shitloc, psoffsettime, boneindex )
{
    if ( isdefined( self.lz_owner ) && !isdefined( self.lz_end ) )
        return;

    if ( isdefined( attacker ) && isplayer( attacker ) && isdefined( damage ) && damage > 0 && !( isdefined( self.team ) && self.team == attacker.team ) )
    {
        on = lz_on( attacker );
        melee = isdefined( meansofdeath ) && meansofdeath == "MOD_MELEE";

        if ( on && lz_v( "onehit" ) )
            damage = self.health + 1000;
        else
        {
            if ( melee )
                pct = attacker lz_stat( "melee" );
            else
                pct = attacker lz_stat( "gun" );

            if ( on && melee )
                pct = pct * lz_v( "melee" ) / 100;
            else if ( on )
            {
                pct = pct * lz_v( "dmg" ) / 100;

                if ( isdefined( shitloc ) && ( shitloc == "head" || shitloc == "helmet" ) )
                    pct = pct * lz_v( "head" ) / 100;
            }

            if ( pct != 100 )
                damage = lz_max( 1, int( damage * pct / 100 ) );
        }
    }

    self [[ level.lz.actor_damage ]]( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, shitloc, psoffsettime, boneindex );
}

// chamada pelo jogo logo depois de somar os pontos
lz_points( player, zombie_team, points )
{
    if ( isdefined( level.lz.point_func ) )
        level [[ level.lz.point_func ]]( player, zombie_team, points );

    if ( !isdefined( player ) || !isdefined( points ) )
        return;

    pct = player lz_stat( "money" );

    if ( lz_on( player ) )
        pct = pct * lz_v( "points" ) / 100;

    if ( pct == 100 )
        return;

    if ( !isdefined( player.lz_rest ) )
        player.lz_rest = 0;

    player.lz_rest = player.lz_rest + points * ( pct - 100 ) / 100;
    extra = int( player.lz_rest / 10 ) * 10;
    player.lz_rest = player.lz_rest - extra;
    player lz_add_money( extra );
}

lz_add_money( n )
{
    self.score = lz_max( 0, self.score + n );
    self.pers["score"] = self.score;
}

lz_max_zombies( max )
{
    if ( isdefined( level.lz.max_func ) )
        n = [[ level.lz.max_func ]]( max );
    else
        n = maps\mp\zombies\_zm::default_max_zombie_func( max );

    return lz_max( 1, int( n * lz_v( "zqty" ) / 100 ) );
}

// pulo alto, gravidade baixa e voo passam por cima do mapa: aqui o jogo mataria o jogador
lz_area_check()
{
    if ( lz_on( self ) && ( lz_v( "god" ) || lz_v( "jump" ) > 39 || lz_v( "grav" ) < 800 || isdefined( self.lz_fly ) ) )
        return 0;

    if ( self lz_jump_height() > 39 )
        return 0;

    if ( isdefined( level.lz.area_func ) )
        return self [[ level.lz.area_func ]]();

    return 1;
}

// ---------------------------------------------------------------- lacos

lz_world_loop()
{
    level endon( "end_game" );

    for (;;)
    {
        wait 1;
        lz_view_dvars();
        want = lz_pick( lz_v( "zspeed" ), undefined, "walk", "run" );

        if ( lz_v( "zspeed" ) == 3 )
            want = "sprint";

        zombies = get_round_enemy_array();

        foreach ( z in zombies )
        {
            if ( !isdefined( z ) || !isalive( z ) )
                continue;

            if ( isdefined( want ) && isdefined( z.animname ) && z.animname == "zombie" && isdefined( z.zombie_init_done ) && isdefined( z.has_legs ) && z.has_legs && isdefined( z.zombie_move_speed ) && z.zombie_move_speed != want )
                z set_zombie_run_cycle( want );
        }

        if ( lz_v( "nodenizen" ) && isdefined( level.zombie_screecher_count ) && level.zombie_screecher_count > 0 )
        {
            ais = getaispeciesarray( level.zombie_team, "all" );

            foreach ( ai in ais )
            {
                if ( isdefined( ai ) && isalive( ai ) && isdefined( ai.isscreecher ) && ai.isscreecher )
                    ai dodamage( ai.health + 666, ai.origin );
            }
        }
    }
}

// setdvar vale para o console do host e a tela dividida; o jogo refaz a camera ao renascer, por isso repete
lz_view_dvars()
{
    if ( lz_v( "fov" ) != 65 || isdefined( level.lz.fov_on ) )
    {
        setdvar( "cg_fov", lz_v( "fov" ) );
        level.lz.fov_on = 1;
    }

    if ( lz_v( "nofog" ) || isdefined( level.lz.fog_on ) )
    {
        setdvar( "r_fog", 1 - lz_v( "nofog" ) );
        level.lz.fog_on = 1;
    }
}

lz_player_init()
{
    self endon( "disconnect" );
    self waittill( "spawned_player" );

    while ( !level.lz.ready )
        wait 0.1;

    self thread lz_player_loop();
    self thread lz_jump_loop();

    self thread lz_bank_loop();
    self thread lz_aura_loop();
    self thread lz_revive_loop();
    self thread lz_respawn_loop();
    self thread lz_soul_loop();
    self thread lz_menu_loop();

    if ( !self ishost() )
        self iprintlnbold( "^2Classes e upgrades: ^7segure ^3[{+speed_throw}] ^7e aperte ^3[{+melee}]" );
    else
    {
        self thread lz_counter_loop();
        self iprintlnbold( "^2LEVE ZOMBIES 1.5 ^7pronto!  Segure ^3[{+speed_throw}] ^7e aperte ^3[{+melee}]" );
    }
}

lz_player_loop()
{
    self endon( "disconnect" );
    level endon( "end_game" );
    tick = 0;

    for (;;)
    {
        wait 0.1;
        tick++;

        if ( !isalive( self ) || self.sessionstate != "playing" )
            continue;

        on = lz_on( self );
        down = self maps\mp\zombies\_zm_laststand::player_is_in_laststand();

        if ( on && lz_v( "money" ) && self.score < 50000 )
            self lz_add_money( 50000 - self.score );

        if ( on && lz_v( "ammo" ) && !down )
            self lz_ammo( lz_v( "ammo" ) );

        if ( tick % 5 != 0 )
            continue;

        // cada bloco devolve ao normal uma vez quando a opcao e desligada
        speed = self lz_stat( "speed" );

        if ( on )
            speed = speed * lz_v( "speed" ) / 100;

        if ( speed != 100 && !down )
        {
            self setmovespeedscale( speed / 100 );
            self.lz_speed = 1;
        }
        else if ( isdefined( self.lz_speed ) )
        {
            self setmovespeedscale( 1 );
            self.lz_speed = undefined;
        }

        if ( !down )
            self lz_health();

        sprint = 4 + self lz_stat( "sprint" );

        if ( sprint != 4 )
        {
            self setsprintduration( sprint );
            self.lz_stam = 1;
        }
        else if ( isdefined( self.lz_stam ) )
        {
            self setsprintduration( 4 );
            self.lz_stam = undefined;
        }

        self lz_attack_perks();

        if ( on && lz_v( "ignore" ) )
        {
            self.ignoreme = 1;
            self.lz_ign = 1;
        }
        else if ( isdefined( self.lz_ign ) )
        {
            self.ignoreme = 0;
            self.lz_ign = undefined;
        }

        if ( on && lz_v( "sprint" ) )
        {
            if ( !self hasperk( "specialty_unlimitedsprint" ) )
                self setperk( "specialty_unlimitedsprint" );

            self.lz_sprint = 1;
        }
        else if ( isdefined( self.lz_sprint ) )
        {
            self unsetperk( "specialty_unlimitedsprint" );
            self.lz_sprint = undefined;
        }

        if ( on && lz_v( "keep" ) )
        {
            self._retain_perks = 1;
            self.lz_keep = 1;
        }
        else if ( isdefined( self.lz_keep ) )
        {
            self._retain_perks = undefined;
            self.lz_keep = undefined;
        }

        self lz_client_view( on );

        if ( on && lz_v( "allperks" ) && !down && tick % 30 == 0 )
            self thread lz_give_all_perks();
    }
}

// vida: a opcao do host troca a base; upgrade e classe somam por cima
lz_health()
{
    bonus = self lz_stat( "hp" );
    custom = 0;

    if ( lz_on( self ) )
        custom = lz_v( "hp" );

    if ( custom > 0 || bonus > 0 )
    {
        want = custom;

        if ( custom == 0 )
        {
            want = 100;

            if ( self hasperk( "specialty_armorvest" ) )
                want = level.zombie_vars["zombie_perk_juggernaut_health"];
        }

        want = want + bonus;

        if ( self.maxhealth != want )
        {
            self setmaxhealth( want );
            self.health = self.maxhealth;
        }

        self.lz_hp = 1;
    }
    else if ( isdefined( self.lz_hp ) )
    {
        self maps\mp\zombies\_zm_perks::perk_set_max_health_if_jugg( "jugg_upgrade", 0, 1 );
        self.lz_hp = undefined;
    }

    heal = self lz_stat( "regen" );

    if ( heal > 0 && self.health > 0 && self.health < self.maxhealth )
    {
        h = self.health + heal;

        if ( h > self.maxhealth )
            h = self.maxhealth;

        self.health = h;
    }
}

lz_client_view( on )
{
    third = on && lz_v( "third" );

    if ( !isdefined( self.lz_third ) )
        self.lz_third = 0;

    if ( third != self.lz_third )
    {
        self setclientthirdperson( third );
        self.lz_third = third;
    }
}

lz_ammo( mode )
{
    w = self getcurrentweapon();

    if ( !isdefined( w ) || w == "none" || !self hasweapon( w ) )
        return;

    if ( is_offhand_weapon( w ) || is_melee_weapon( w ) )
        return;

    if ( mode == 2 )
        self setweaponammoclip( w, weaponclipsize( w ) );

    if ( self getweaponammostock( w ) < weaponmaxammo( w ) )
        self setweaponammostock( w, weaponmaxammo( w ) );
}

lz_jump_height()
{
    h = 39;

    if ( lz_on( self ) )
        h = lz_v( "jump" );

    return h + self lz_stat( "jump" );
}

lz_jump_loop()
{
    self endon( "disconnect" );
    level endon( "end_game" );
    ground = 1;

    for (;;)
    {
        wait 0.05;

        if ( !isalive( self ) || self lz_jump_height() <= 39 || isdefined( self.lz_fly ) )
        {
            ground = 0;
            continue;
        }

        now = self isonground();

        if ( ground && !now && self jumpbuttonpressed() )
        {
            v = self getvelocity();

            if ( v[2] > 0 )
                self setvelocity( ( v[0], v[1], sqrt( 2 * lz_v( "grav" ) * self lz_jump_height() ) ) );
        }

        ground = now;
    }
}

lz_counter_loop()
{
    self endon( "disconnect" );
    hud = undefined;

    for (;;)
    {
        wait 0.5;

        if ( !lz_v( "counter" ) || level.intermission )
        {
            if ( isdefined( hud ) )
                hud destroy();

            hud = undefined;
            continue;
        }

        if ( !isdefined( hud ) )
        {
            hud = self lz_hud( 0, 4, 1.4, 5 );
            hud.horzalign = "center";
            hud.alignx = "center";
            hud.color = ( 1, 0.5, 0.2 );
        }

        hud setvalue( level.zombie_total + get_round_enemy_array().size );
    }
}

// ---------------------------------------------------------------- acoes

lz_msg( text )
{
    self iprintln( "^2LZ: ^7" + text );
}

lz_do( act, arg )
{
    targets = lz_targets();

    switch ( act )
    {
        case "profile":
            lz_profile( arg );
            self lz_msg( "perfil aplicado" );
            break;
        case "heal":
            foreach ( p in targets )
            {
                if ( !p maps\mp\zombies\_zm_laststand::player_is_in_laststand() )
                    p.health = p.maxhealth;
            }

            break;
        case "revive":
            foreach ( p in get_players() )
            {
                if ( p maps\mp\zombies\_zm_laststand::player_is_in_laststand() )
                    p thread maps\mp\zombies\_zm_laststand::auto_revive( p );
            }

            break;
        case "fly":
            self lz_toggle_fly();
            break;
        case "money":
            foreach ( p in targets )
                p lz_add_money( arg );

            break;
        case "bus":
            self lz_bus_call();
            break;
        case "buswhere":
            self lz_bus_where();
            break;
        case "bankin":
            self lz_bank_in( arg );
            break;
        case "bankout":
            self lz_bank_out( arg );
            break;
        case "bankset":
            self lz_bank_restore();
            break;
        case "zero":
            foreach ( p in targets )
                p lz_add_money( 0 - p.score );

            break;
        case "weapon":
            foreach ( p in targets )
                p thread lz_give_weapon( arg );

            break;
        case "pap":
            foreach ( p in targets )
                p thread lz_pap();

            break;
        case "fill":
            foreach ( p in targets )
                p lz_fill();

            break;
        case "perks":
            foreach ( p in targets )
                p thread lz_give_all_perks();

            break;
        case "noperks":
            foreach ( p in targets )
                p thread lz_take_all_perks();

            break;
        case "powerup":
            pos = self.origin + anglestoforward( ( 0, self.angles[1], 0 ) ) * 90;
            level thread maps\mp\zombies\_zm_powerups::specific_powerup_drop( arg, pos );
            break;
        case "kill":
            level thread lz_kill_all();
            break;
        case "round":
            level thread lz_round( level.round_number + arg );
            break;
        case "doors":
            level thread lz_doors( self );
            break;
        case "power":
            level thread maps\mp\zombies\_zm_game_module::turn_power_on_and_open_doors();
            self lz_msg( "energia ligada" );
            break;
        case "savepos":
            self.lz_pos = self.origin;
            self.lz_ang = self getplayerangles();
            self lz_msg( "lugar salvo" );
            break;
        case "loadpos":
            if ( isdefined( self.lz_pos ) )
            {
                self setorigin( self.lz_pos );
                self setplayerangles( self.lz_ang );
            }
            else
                self lz_msg( "salve um lugar primeiro" );

            break;
        case "bring":
            foreach ( p in get_players() )
            {
                if ( p != self )
                    p setorigin( self.origin );
            }

            break;
    }
}

lz_kill_all()
{
    zombies = get_round_enemy_array();

    foreach ( z in zombies )
    {
        if ( isdefined( z ) && isalive( z ) )
            z dodamage( z.health + 666, z.origin );
    }
}

lz_round( target )
{
    if ( isdefined( level.lz.rounding ) || flag( "dog_round" ) )
        return;

    level.lz.rounding = 1;

    if ( target < 1 )
        target = 1;

    if ( target > 250 )
        target = 250;

    // o proprio jogo soma 1 quando o round termina
    level.round_number = target - 1;
    level.zombie_total = 0;
    lz_kill_all();
    wait 2;
    level.zombie_total = 0;
    lz_kill_all();
    level.lz.rounding = undefined;
}

lz_doors( player )
{
    setdvar( "zombie_unlock_all", 1 );
    names = strtok( "zombie_door zombie_airlock_buy zombie_debris", " " );

    foreach ( name in names )
    {
        ents = getentarray( name, "targetname" );

        foreach ( ent in ents )
        {
            if ( !isdefined( ent ) )
                continue;

            ent notify( "trigger", player, 1 );
            wait 0.05;
        }
    }

    wait 1;
    setdvar( "zombie_unlock_all", 0 );
    player lz_msg( "portas abertas" );
}

lz_toggle_fly()
{
    if ( isdefined( self.lz_fly ) )
    {
        self notify( "lz_stop_fly" );
        self unlink();
        self.lz_fly delete();
        self.lz_fly = undefined;
        self.lz_safe_until = gettime() + 5000;
        self lz_msg( "voo desligado" );
        return;
    }

    if ( self maps\mp\zombies\_zm_laststand::player_is_in_laststand() )
        return;

    self.lz_fly = spawn( "script_origin", self.origin );
    self playerlinkto( self.lz_fly );
    self thread lz_fly_loop();
    self lz_msg( "voo ligado: feche o menu e use os analogicos" );
}

lz_fly_loop()
{
    self endon( "disconnect" );
    self endon( "lz_stop_fly" );

    for (;;)
    {
        wait 0.05;
        m = self getnormalizedmovement();
        ang = self getplayerangles();
        dir = anglestoforward( ang ) * m[0] + anglestoright( ang ) * m[1];

        if ( length( dir ) > 0.2 )
            self.lz_fly moveto( self.lz_fly.origin + dir * 35, 0.05 );
    }
}

// ---------------------------------------------------------------- armas

lz_give_weapon( w )
{
    self endon( "disconnect" );

    if ( self maps\mp\zombies\_zm_laststand::player_is_in_laststand() )
        return;

    self maps\mp\zombies\_zm_weapons::weapon_give( w );
}

lz_pap()
{
    self endon( "disconnect" );
    w = self getcurrentweapon();

    if ( self maps\mp\zombies\_zm_laststand::player_is_in_laststand() || w == "none" )
        return;

    base = maps\mp\zombies\_zm_weapons::get_base_name( w );

    if ( maps\mp\zombies\_zm_weapons::is_weapon_upgraded( w ) || !isdefined( level.zombie_weapons[base] ) || !maps\mp\zombies\_zm_weapons::can_upgrade_weapon( w ) )
    {
        self lz_msg( "esta arma nao tem melhoria" );
        return;
    }

    up = maps\mp\zombies\_zm_weapons::get_upgrade_weapon( w, 0 );
    self takeweapon( w );
    self giveweapon( up, 0, self maps\mp\zombies\_zm_weapons::get_pack_a_punch_weapon_options( up ) );
    self givestartammo( up );
    self switchtoweapon( up );
}

lz_fill()
{
    list = self getweaponslist( 1 );

    foreach ( w in list )
    {
        self givemaxammo( w );
        self setweaponammoclip( w, weaponclipsize( w ) );
    }
}

// ---------------------------------------------------------------- perks

lz_find_perks()
{
    list = [];
    trigs = getentarray( "zombie_vending", "targetname" );

    foreach ( t in trigs )
    {
        if ( isdefined( t.script_noteworthy ) && issubstr( t.script_noteworthy, "specialty_" ) && t.script_noteworthy != "specialty_weapupgrade" && !isinarray( list, t.script_noteworthy ) )
            list[list.size] = t.script_noteworthy;
    }

    if ( isdefined( level._custom_perks ) )
    {
        keys = getarraykeys( level._custom_perks );

        foreach ( k in keys )
        {
            if ( issubstr( k, "specialty_" ) && !isinarray( list, k ) )
                list[list.size] = k;
        }
    }

    return list;
}

lz_perk_name( p )
{
    switch ( p )
    {
        case "specialty_armorvest":
            return "Juggernog";
        case "specialty_quickrevive":
            return "Quick Revive";
        case "specialty_fastreload":
            return "Speed Cola";
        case "specialty_rof":
            return "Double Tap";
        case "specialty_longersprint":
            return "Stamin-Up";
        case "specialty_additionalprimaryweapon":
            return "Mule Kick (3 armas)";
        case "specialty_deadshot":
            return "Deadshot";
        case "specialty_flakjacket":
            return "PhD Flopper";
        case "specialty_scavenger":
            return "Tombstone";
        case "specialty_finalstand":
            return "Who's Who";
        case "specialty_grenadepulldeath":
            return "Electric Cherry";
        case "specialty_nomotionsensor":
            return "Vulture Aid";
    }

    return p;
}

lz_perk_give( p )
{
    if ( self hasperk( p ) || self maps\mp\zombies\_zm_perks::has_perk_paused( p ) )
        return;

    self maps\mp\zombies\_zm_perks::give_perk( p, 0 );
}

lz_perk_take( p )
{
    if ( !self hasperk( p ) || self lz_from_upgrade( p ) )
        return;

    // "nao perder perks" faria o jogo recusar a retirada
    keep = self._retain_perks;
    self._retain_perks = undefined;
    self notify( p + "_stop" );
    wait 0.1;
    self._retain_perks = keep;

    if ( self hasperk( p ) )
    {
        self unsetperk( p );
        self.num_perks--;
        self maps\mp\zombies\_zm_perks::set_perk_clientfield( p, 0 );
    }
}

lz_give_all_perks()
{
    self endon( "disconnect" );

    if ( isdefined( self.lz_perking ) || self maps\mp\zombies\_zm_laststand::player_is_in_laststand() )
        return;

    self.lz_perking = 1;

    foreach ( p in level.lz.perks )
    {
        // Tombstone e Who's Who mudam o jeito de morrer: so entram se escolhidos na mao
        if ( p == "specialty_scavenger" || p == "specialty_finalstand" )
            continue;

        self lz_perk_give( p );
        wait 0.1;
    }

    self.lz_perking = undefined;
}

lz_take_all_perks()
{
    self endon( "disconnect" );

    if ( lz_v( "allperks" ) )
    {
        lz_put( "allperks", 0 );
        lz_changed();
    }

    foreach ( p in level.lz.perks )
        self lz_perk_take( p );
}

lz_perk_flip( p )
{
    if ( self hasperk( p ) )
    {
        if ( lz_v( "allperks" ) )
        {
            lz_put( "allperks", 0 );
            lz_changed();
        }

        foreach ( t in lz_targets() )
            t thread lz_perk_take( p );
    }
    else
    {
        foreach ( t in lz_targets() )
            t thread lz_perk_give( p );
    }
}

// ---------------------------------------------------------------- onibus (TranZit)

lz_bus_stop_name( id )
{
    switch ( id )
    {
        case "depot":
            return "Rodoviaria";
        case "diner":
            return "Lanchonete";
        case "farm":
            return "Fazenda";
        case "power":
            return "Usina";
    }

    return "Cidade";
}

lz_bus_near( pos )
{
    best = undefined;

    foreach ( id in strtok( "depot diner farm power town", " " ) )
    {
        node = getvehiclenode( id, "script_noteworthy" );

        if ( isdefined( node ) && ( !isdefined( best ) || distancesquared( pos, node.origin ) < distancesquared( pos, best.node.origin ) ) )
        {
            best = spawnstruct();
            best.id = id;
            best.node = node;
        }
    }

    return best;
}

lz_bus_where()
{
    stop = lz_bus_near( level.the_bus.origin );
    m = int( distance( self.origin, level.the_bus.origin ) * 0.0254 );

    if ( isdefined( stop ) )
        self iprintlnbold( "^3Onibus: ^7perto da " + lz_bus_stop_name( stop.id ) + ", a " + m + " m de voce" );
}

// motivo para nao trazer agora, ou undefined
lz_bus_problem()
{
    bus = level.the_bus;

    if ( !isdefined( bus ) || !isdefined( bus.ismoving ) || !isdefined( level.flag["OnPriDoorYar"] ) || !isdefined( level.flag["OnPriDoorYar2"] ) || !flag( "OnPriDoorYar" ) && !flag( "OnPriDoorYar2" ) )
        return "abra a porta da rodoviaria primeiro";

    if ( isdefined( level.flag["ambush_round"] ) && flag( "ambush_round" ) )
        return "o onibus esta sendo atacado";

    if ( isdefined( bus.disabled_by_emp ) && bus.disabled_by_emp || isdefined( bus.pre_disabled_by_emp ) && bus.pre_disabled_by_emp )
        return "o onibus esta sem energia";

    if ( isdefined( bus.numplayerson ) && bus.numplayerson > 0 )
        return "tem gente dentro do onibus";

    return undefined;
}

lz_bus_street_busy( node )
{
    foreach ( p in get_players() )
    {
        if ( isalive( p ) && distancesquared( p.origin, node.origin ) < 144400 )
            return 1;
    }

    return 0;
}

lz_bus_call()
{
    level endon( "end_game" );
    lz = level.lz;

    if ( !isdefined( lz.bus_used ) )
        lz.bus_used = 0;

    if ( isdefined( lz.bus_busy ) )
    {
        self lz_msg( "o onibus ja esta vindo" );
        return;
    }

    if ( lz.bus_used >= lz_v( "bus" ) && lz_v( "bus" ) < 99 )
    {
        self lz_msg( "^1acabaram as chamadas desta partida" );
        return;
    }

    why = lz_bus_problem();
    stop = lz_bus_near( self.origin );

    if ( isdefined( why ) || !isdefined( stop ) )
    {
        if ( isdefined( why ) )
            self lz_msg( "^1" + why );

        return;
    }

    lz.bus_busy = 1;
    // o jogador pode sair da partida no meio: o resto roda no level
    level thread lz_bus_bring( stop );
}

lz_bus_bring( stop )
{
    level endon( "end_game" );
    bus = level.the_bus;
    lz_say( "^3Onibus a caminho: ^7" + lz_bus_stop_name( stop.id ) + ". Fique perto, mas fora da rua!" );

    // parado num ponto: pede a saida normal do jogo, que solta os bloqueios e avisa com a buzina
    t = 0;

    while ( !bus.ismoving && t < 40 )
    {
        bus notify( "depart_early" );
        wait 0.5;
        t++;
    }

    t = 0;

    while ( lz_bus_street_busy( stop.node ) && t < 40 )
    {
        if ( t % 10 == 0 )
            lz_say( "^1Saia da rua para o onibus chegar" );

        wait 0.5;
        t++;
    }

    why = lz_bus_problem();

    if ( !bus.ismoving )
        why = "o onibus nao conseguiu sair";
    else if ( lz_bus_street_busy( stop.node ) )
        why = "tem gente na rua";

    if ( isdefined( why ) )
    {
        lz_say( "^1Onibus cancelado: ^7" + why + ". Nao gastou chamada." );
        level.lz.bus_busy = undefined;
        return;
    }

    // forcestop e do proprio jogo: segura o onibus mesmo se ninguem estiver na area da parada
    bus.forcestop = 1;
    bus setspeedimmediate( 0, 30, 30 );
    wait 0.2;

    foreach ( z in get_round_enemy_array() )
    {
        if ( isdefined( z ) && isalive( z ) && distancesquared( z.origin, stop.node.origin ) < 90000 )
            z dodamage( z.health + 666, z.origin );
    }

    bus attachpath( stop.node );
    bus.currentnode = stop.node;
    wait 0.1;
    bus notify( "noteworthy", stop.id, stop.node );
    level.lz.bus_used++;
    left = lz_v( "bus" ) - level.lz.bus_used;

    if ( lz_v( "bus" ) >= 99 )
        lz_say( "^2O onibus chegou! ^7Ele espera 45 segundos." );
    else
        lz_say( "^2O onibus chegou! ^7Ele espera 45 segundos. Chamadas restantes: " + lz_max( 0, left ) );

    wait 45;
    bus.forcestop = 0;
    level.lz.bus_busy = undefined;
}

lz_say( text )
{
    foreach ( p in get_players() )
        p iprintlnbold( text );
}

lz_bus_items()
{
    if ( !isdefined( level.the_bus ) )
        return;

    lz_item( "act", "Chamar o onibus", "bus" );
    lz_item( "act", "Onde esta o onibus?", "buswhere" );
}

// ---------------------------------------------------------------- banco

// O cofre do jogo ja funciona offline, mas o saldo comeca em 0. account_value vai de 0 a 250 (x1000).
// O script do jogo nao grava arquivos: o saldo fica numa dvar (dura ate fechar o jogo), tambem vai
// para a estatistica do perfil, e o jogador pode digitar de volta o valor que anotou.
lz_bank_loop()
{
    self endon( "disconnect" );

    if ( !isdefined( self.account_value ) )
        self.account_value = 0;

    // online quem manda e o banco oficial
    if ( !sessionmodeisonlinegame() )
    {
        v = lz_bank_read( self.name );

        if ( v < 0 )
        {
            v = self maps\mp\zombies\_zm_stats::get_map_stat( "depositBox", "zm_transit" );

            if ( !isdefined( v ) )
                v = 0;
        }

        self.account_value = lz_bank_fit( v );
    }

    last = self.account_value;
    self thread lz_bank_remind();

    if ( last > 0 )
        self lz_msg( "seu banco tem ^2$" + last * 1000 );

    for (;;)
    {
        wait 0.5;

        if ( self.account_value == last )
            continue;

        last = self.account_value;
        self lz_msg( "banco: ^2$" + last * 1000 );
        lz_bank_write( self.name, last );
        self maps\mp\zombies\_zm_stats::set_map_stat( "depositBox", last, "zm_transit" );
    }
}

lz_bank_remind()
{
    self endon( "disconnect" );
    level waittill( "end_game" );
    wait 1;

    if ( self.account_value > 0 )
        self iprintlnbold( "^3Banco: ^2$" + self.account_value * 1000 + " ^7- anote antes de desligar" );
}

lz_bank_fit( v )
{
    v = int( v );

    if ( v < 0 )
        return 0;

    if ( v > 250 )
        return 250;

    return v;
}

// -1 quando este jogador ainda nao tem saldo guardado
lz_bank_read( name )
{
    foreach ( e in strtok( getdvar( #"lz_bank" ), ";" ) )
    {
        kv = strtok( e, "=" );

        if ( kv.size == 2 && kv[0] == name )
            return int( kv[1] );
    }

    return -1;
}

lz_bank_write( name, v )
{
    out = name + "=" + v;
    n = 1;

    // guarda ate 8 jogadores, o mais recente primeiro
    foreach ( e in strtok( getdvar( #"lz_bank" ), ";" ) )
    {
        kv = strtok( e, "=" );

        if ( kv.size == 2 && kv[0] != name && n < 8 )
        {
            out = out + ";" + e;
            n++;
        }
    }

    setdvar( "lz_bank", out );
}

// k em milhares; 0 = tudo o que der
lz_bank_in( k )
{
    if ( k == 0 )
        k = int( self.score / 1000 );

    if ( k > 250 - self.account_value )
        k = 250 - self.account_value;

    if ( k < 1 || self.score < k * 1000 )
    {
        self lz_msg( "^1nao da para depositar" );
        return;
    }

    self lz_add_money( 0 - k * 1000 );
    self.account_value = self.account_value + k;
}

lz_bank_out( k )
{
    if ( k == 0 || k > self.account_value )
        k = self.account_value;

    if ( k < 1 )
    {
        self lz_msg( "^1o banco esta vazio" );
        return;
    }

    self.account_value = self.account_value - k;
    self lz_add_money( k * 1000 );
}

lz_bank_digit( id )
{
    if ( isdefined( self.lz_digits ) && isdefined( self.lz_digits[id] ) )
        return self.lz_digits[id];

    return 0;
}

lz_bank_turn( id, dir )
{
    max = 9;

    if ( id == 100 )
        max = 2;

    n = self lz_bank_digit( id ) + dir;

    if ( n > max )
        n = 0;

    if ( n < 0 )
        n = max;

    if ( !isdefined( self.lz_digits ) )
        self.lz_digits = [];

    self.lz_digits[id] = n;
}

lz_bank_restore()
{
    v = lz_bank_fit( self lz_bank_digit( 100 ) * 100 + self lz_bank_digit( 10 ) * 10 + self lz_bank_digit( 1 ) );
    self.account_value = v;
    self.lz_digits = undefined;
}

lz_bank_items()
{
    lz_menu( "bank", "BANCO" );
    lz_item( "bank", "Meu saldo" );
    lz_item( "act", "Guardar 1000", "bankin", 1 );
    lz_item( "act", "Guardar 10000", "bankin", 10 );
    lz_item( "act", "Guardar tudo", "bankin", 0 );
    lz_item( "act", "Sacar 1000", "bankout", 1 );
    lz_item( "act", "Sacar 10000", "bankout", 10 );
    lz_item( "act", "Sacar tudo", "bankout", 0 );
    lz_item( "sub", "Recuperar valor anotado", "note" );
    lz_menu( "note", "VALOR QUE EU ANOTEI" );
    lz_item( "digit", "Centena de mil", 100 );
    lz_item( "digit", "Dezena de mil", 10 );
    lz_item( "digit", "Milhar", 1 );
    lz_item( "digit", "Total", 0 );
    lz_item( "act", "Confirmar", "bankset" );
}

// ---------------------------------------------------------------- classes e upgrades

lz_build_shop()
{
    lz = level.lz;
    lz.price = lz_list( "1000 2000 3500 5500 8000" );
    lz.classprice = 2500;
    lz.ups = [];
    lz.classes = [];
    //      id        texto                          atributo  por nivel  niveis
    lz_up( "gun", "Dano do tiro (+20%)", "gun", 20, 5 );
    lz_up( "melee", "Dano corpo a corpo (+40%)", "melee", 40, 5 );
    lz_up( "attack", "Velocidade de ataque", "attack", 1, 3 );
    lz_up( "speed", "Velocidade (+6%)", "speed", 6, 5 );
    lz_up( "sprint", "Folego (+2s correndo)", "sprint", 2, 5 );
    lz_up( "jump", "Pulo mais alto", "jump", 12, 5 );
    lz_up( "hp", "Vida maxima (+25)", "hp", 25, 5 );
    lz_up( "regen", "Minha recuperacao", "regen", 2, 5 );
    lz_up( "revive", "Levantar amigo rapido", "revive", 14, 5 );
    lz_up( "money", "Dinheiro ganho (+15%)", "money", 15, 5 );

    c = lz_class( "shooter", "Atirador", "Atirador: tiro +30%", ( 0.4, 0.7, 1 ), "powerup_on_solo" );
    c.stat["gun"] = 30;
    c = lz_class( "strong", "Forte", "Forte: corpo a corpo e vida", ( 1, 0.4, 0.3 ), "powerup_on_red jugger_light" );
    c.stat["melee"] = 150;
    c.stat["hp"] = 50;
    c = lz_class( "fast", "Rapido", "Rapido: anda e corre mais", ( 1, 0.9, 0.3 ), "marathon_light sleight_light" );
    c.stat["speed"] = 15;
    c.stat["sprint"] = 6;
    c = lz_class( "trader", "Mercador", "Mercador: dinheiro +30%", ( 1, 0.65, 0.1 ), "powerup_on_caution" );
    c.stat["money"] = 30;
    c = lz_class( "medic", "Medico", "Medico: cura e levanta rapido", ( 0.4, 1, 0.5 ), "powerup_on" );
    c.stat["revive"] = 30;
    c.stat["regen"] = 4;
    c.stat["hp"] = 25;
    c = lz_class( "vampire", "Vampiro", "Vampiro: matar cura", ( 0.9, 0.1, 0.2 ), "powerup_on_red jugger_light powerup_on_caution" );
    c.stat["melee"] = 60;
    c.stat["speed"] = 8;
    lz_class( "necro", "Necromante", "Necromante: almas e aliados", ( 0.6, 1, 0.6 ), "powerup_on" );
    lz_build_ghouls();
}

lz_up( id, label, stat, step, max )
{
    u = spawnstruct();
    u.id = id;
    u.label = label;
    u.stat = stat;
    u.step = step;
    u.max = max;
    level.lz.ups[id] = u;
}

lz_class( id, name, label, color, fx )
{
    c = spawnstruct();
    c.id = id;
    c.name = name;
    c.label = label;
    c.color = color;
    c.fx = strtok( fx, " " );
    c.stat = [];
    level.lz.classes[id] = c;
    return c;
}

lz_level( id )
{
    if ( isdefined( self.lz_ups ) && isdefined( self.lz_ups[id] ) )
        return self.lz_ups[id];

    return 0;
}

// soma da classe com os upgrades; dano, velocidade e dinheiro partem de 100%
lz_stat( stat )
{
    n = 0;

    if ( stat == "gun" || stat == "melee" || stat == "speed" || stat == "money" )
        n = 100;

    if ( isdefined( level.lz.ups[stat] ) )
        n = n + self lz_level( stat ) * level.lz.ups[stat].step;

    if ( isdefined( self.lz_class ) && isdefined( self.lz_class.stat[stat] ) )
        n = n + self.lz_class.stat[stat];

    if ( self lz_is( "vampire" ) && self lz_rage() )
    {
        if ( stat == "gun" || stat == "melee" )
            n = n + 50;

        if ( stat == "speed" )
            n = n + 17;
    }

    return n;
}

lz_pay( cost )
{
    if ( self.score < cost )
    {
        self lz_msg( "^1dinheiro insuficiente" );
        return 0;
    }

    self maps\mp\zombies\_zm_score::minus_to_player_score( cost, 1 );
    return 1;
}

lz_buy( id )
{
    u = level.lz.ups[id];
    n = self lz_level( id );

    if ( n >= u.max )
    {
        self lz_msg( "ja esta no maximo" );
        return;
    }

    if ( !self lz_pay( level.lz.price[n] ) )
        return;

    if ( !isdefined( self.lz_ups ) )
        self.lz_ups = [];

    self.lz_ups[id] = n + 1;

    if ( id == "attack" )
    {
        if ( n == 0 )
            self lz_msg( "troca de arma e faca mais rapidas" );
        else if ( n == 1 )
            self lz_msg( "recarga mais rapida" );
        else
            self lz_msg( "tiro mais rapido" );
    }
    else
        self lz_msg( "upgrade comprado" );
}

// a primeira escolha e gratis; trocar depois custa dinheiro
lz_pick_class( id )
{
    c = level.lz.classes[id];

    if ( isdefined( self.lz_class ) && self.lz_class.id == id )
        return;

    first = !isdefined( self.lz_class );

    if ( !first && !self lz_pay( level.lz.classprice ) )
        return;

    self.lz_class = c;
    self iprintlnbold( "^3Classe: ^7" + c.name );

    if ( id == "strong" )
        self lz_strong_weapon();

    if ( id == "trader" && first )
        self lz_add_money( 1000 );

    if ( id == "necro" )
    {
        if ( first )
            self lz_add_souls( 16 );

        self iprintln( "^2Mate para juntar almas. ^7Mirar + direcional para baixo repete o ultimo aliado" );
    }

    if ( id == "vampire" )
        self iprintln( "^1Matar cura. ^7Encha o sangue para entrar em frenesi" );

    self lz_class_label();
    self lz_soul_hud();
}

// so entra arma que o mapa registrou e carregou; onde nao ha, a classe fica com o dano e a vida
lz_strong_weapon()
{
    if ( !isdefined( level._melee_weapons ) || self maps\mp\zombies\_zm_laststand::player_is_in_laststand() )
        return;

    best = undefined;

    foreach ( m in level._melee_weapons )
    {
        if ( m.weapon_name == "tazer_knuckles_zm" || m.weapon_name == "bowie_knife_zm" && !isdefined( best ) )
            best = m.weapon_name;
    }

    if ( !isdefined( best ) || self hasweapon( best ) )
        return;

    old = self get_player_melee_weapon();

    if ( isdefined( old ) && self hasweapon( old ) )
        self takeweapon( old );

    self giveweapon( best );
    self set_player_melee_weapon( best );
}

lz_respawn_loop()
{
    self endon( "disconnect" );

    for (;;)
    {
        self waittill( "spawned_player" );
        wait 1;

        if ( isdefined( self.lz_class ) && self.lz_class.id == "strong" )
            self lz_strong_weapon();
    }
}

lz_class_label()
{
    if ( !isdefined( self.lz_chud ) )
    {
        self.lz_chud = self lz_hud( 10, 22, 1.1, 2 );
        self.lz_chud.alpha = 0.8;
    }

    self.lz_chud.color = self.lz_class.color;
    lz_text( self.lz_chud, self.lz_class.name );
}

lz_from_upgrade( p )
{
    if ( p == "specialty_fastreload" )
        need = 2;
    else if ( p == "specialty_rof" )
        need = 3;
    else
        return 0;

    // comprado na maquina tambem: ai o jogo cuida
    if ( isdefined( self.perks_active ) && isinarray( self.perks_active, p ) )
        return 0;

    return self lz_level( "attack" ) >= need;
}

// quem cai perde os perks da maquina, mas nao o que comprou aqui
lz_attack_perks()
{
    n = self lz_level( "attack" );

    if ( n >= 1 )
    {
        self lz_ensure( "specialty_fastweaponswitch" );
        self lz_ensure( "specialty_fastmeleerecovery" );
    }

    if ( n >= 2 )
        self lz_ensure( "specialty_fastreload" );

    if ( n >= 3 )
        self lz_ensure( "specialty_rof" );
}

lz_ensure( p )
{
    if ( !self hasperk( p ) )
        self setperk( p );
}

// quando o tempo reduzido acaba, usa o levantar automatico do proprio jogo
lz_revive_loop()
{
    self endon( "disconnect" );
    level endon( "end_game" );
    t = 0;
    last = undefined;

    for (;;)
    {
        wait 0.1;
        cut = self lz_stat( "revive" );
        target = undefined;

        if ( cut > 0 && isalive( self ) )
        {
            foreach ( p in get_players() )
            {
                if ( p != self && isdefined( p.revivetrigger ) && isdefined( p.revivetrigger.beingrevived ) && p.revivetrigger.beingrevived == 1 && self maps\mp\zombies\_zm_laststand::is_reviving( p ) )
                    target = p;
            }
        }

        if ( !isdefined( target ) || !isdefined( last ) || last != target )
            t = 0;

        last = target;

        if ( !isdefined( target ) )
            continue;

        t = t + 0.1;
        need = 3;

        if ( self hasperk( "specialty_quickrevive" ) )
            need = 1.5;

        if ( cut > 90 )
            cut = 90;

        if ( t >= need * ( 100 - cut ) / 100 )
        {
            target thread maps\mp\zombies\_zm_laststand::auto_revive( self );
            last = undefined;
            wait 1;
        }
    }
}

// brilho nos pes, com efeitos que o mapa ja carregou
lz_aura_loop()
{
    self endon( "disconnect" );
    shown = "";

    for (;;)
    {
        wait 0.5;
        want = "";

        if ( isdefined( self.lz_class ) && lz_v( "aura" ) && !isdefined( self.lz_noaura ) && isalive( self ) && self.sessionstate == "playing" && !level.intermission && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand() )
            want = self.lz_class.id;

        if ( want == shown )
            continue;

        if ( isdefined( self.lz_aura ) )
            self.lz_aura delete();

        self.lz_aura = undefined;
        shown = want;

        if ( want == "" )
            continue;

        fx = undefined;

        foreach ( name in self.lz_class.fx )
        {
            if ( !isdefined( fx ) && isdefined( level._effect[name] ) )
                fx = level._effect[name];
        }

        if ( !isdefined( fx ) )
            fx = level._effect["powerup_on"];

        ent = spawn( "script_model", self.origin + ( 0, 0, 4 ) );
        ent setmodel( "tag_origin" );
        ent linkto( self );
        self.lz_aura = ent;
        level thread lz_aura_guard( self, ent );
        wait 0.1;

        if ( isdefined( ent ) )
            playfxontag( fx, ent, "tag_origin" );
    }
}

lz_aura_guard( player, ent )
{
    ent endon( "death" );
    player waittill( "disconnect" );
    ent delete();
}

// ---------------------------------------------------------------- vampiro e necromante

lz_ghoul( id, name, cost, life, dmg, speed, delay, fx )
{
    g = spawnstruct();
    g.id = id;
    g.name = name;
    g.cost = cost;
    g.life = life;
    g.dmg = dmg;
    g.speed = speed;
    g.delay = delay;
    g.fx = fx;
    level.lz.ghouls[id] = g;
}

lz_build_ghouls()
{
    lz = level.lz;
    lz.ghouls = [];
    lz.allies = [];
    lz.soulmax = 100;
    lz.pactcost = 40;
    lz.wavecost = 20;
    lz.bloodmax = 20;
    //        id        nome          almas vida(s) dano% passo    pausa  luz
    lz_ghoul( "servant", "Servo", 8, 45, 50, "run", 0.6, "powerup_on" );
    lz_ghoul( "runner", "Corredor", 12, 40, 40, "sprint", 0.1, "powerup_on_caution" );
    lz_ghoul( "bomb", "Explosivo", 12, 25, 200, "sprint", 0, "powerup_on_red" );
    lz_ghoul( "bait", "Isca", 15, 10, 150, "run", 0, "powerup_on_caution" );
    lz_ghoul( "healer", "Curandeiro", 20, 50, 25, "run", 0.6, "powerup_on_solo" );
    lz_ghoul( "brute", "Brutamontes", 25, 60, 100, "run", 0.8, "powerup_on_red" );
}

lz_is( id )
{
    return isdefined( self.lz_class ) && self.lz_class.id == id;
}

lz_souls()
{
    if ( !isdefined( self.lz_soul ) )
        self.lz_soul = 0;

    return self.lz_soul;
}

lz_add_souls( n )
{
    n = self lz_souls() + n;

    if ( n > level.lz.soulmax )
        n = level.lz.soulmax;

    self.lz_soul = lz_max( 0, n );
    self lz_soul_hud();
}

// numero ao lado do nome da classe: almas do necromante ou sangue do vampiro
lz_soul_hud()
{
    necro = self lz_is( "necro" );

    if ( !necro && !self lz_is( "vampire" ) )
    {
        if ( isdefined( self.lz_shud ) )
        {
            self.lz_shud destroy();
            self.lz_nhud destroy();
            self.lz_shud = undefined;
            self.lz_nhud = undefined;
        }

        return;
    }

    if ( !isdefined( self.lz_shud ) )
    {
        self.lz_shud = self lz_hud( 85, 22, 1.1, 2 );
        self.lz_shud.alpha = 0.8;
        self.lz_nhud = self lz_hud( 135, 22, 1.1, 2 );
    }

    text = "Almas";
    n = self lz_souls();

    if ( !necro )
    {
        text = "Sangue";
        n = 0;

        if ( isdefined( self.lz_blood ) )
            n = self.lz_blood;

        if ( self lz_rage() )
        {
            text = "FRENESI";
            n = int( ( self.lz_rage_end - gettime() ) / 1000 );
        }
    }

    lz_text( self.lz_shud, text );
    lz_number( self.lz_nhud, n );
}

lz_rage()
{
    return isdefined( self.lz_rage_end ) && gettime() < self.lz_rage_end;
}

lz_heal( n )
{
    if ( !isalive( self ) || self.health <= 0 || self maps\mp\zombies\_zm_laststand::player_is_in_laststand() )
        return;

    h = self.health + n;

    if ( h > self.maxhealth )
        h = self.maxhealth;

    if ( h > self.health )
        self.health = h;
}

// roda no zumbi que acabou de morrer
lz_on_kill()
{
    a = self.attacker;

    if ( isdefined( self.lz_owner ) || !isdefined( a ) || !isplayer( a ) || !isdefined( a.lz_class ) )
        return;

    n = 1;
    melee = isdefined( self.damagemod ) && self.damagemod == "MOD_MELEE";
    head = isdefined( self.damagelocation ) && ( self.damagelocation == "head" || self.damagelocation == "helmet" );

    if ( melee || head )
        n = 2;

    if ( a lz_is( "necro" ) )
    {
        // morte feita por aliado da dinheiro, mas nao da alma
        if ( !isdefined( self.lz_byally ) )
            a lz_add_souls( n );
    }
    else if ( a lz_is( "vampire" ) )
    {
        heal = 15;

        if ( melee )
            heal = 40;

        if ( a lz_rage() )
        {
            a lz_heal( heal * 2 );
            return;
        }

        a lz_heal( heal );

        if ( !isdefined( a.lz_blood ) )
            a.lz_blood = 0;

        a.lz_blood = a.lz_blood + n;

        if ( a.lz_blood >= level.lz.bloodmax )
        {
            a.lz_blood = 0;
            a.lz_rage_end = gettime() + 12000;
            a iprintlnbold( "^1FRENESI! ^7Mais dano, velocidade e cura" );
        }

        a lz_soul_hud();
    }
}

// mantem o numero do frenesi andando
lz_soul_loop()
{
    self endon( "disconnect" );
    level endon( "end_game" );

    for (;;)
    {
        wait 0.5;

        if ( self lz_is( "vampire" ) )
            self lz_soul_hud();
    }
}

// pacto: gasta almas para nao cair
lz_pact()
{
    if ( !self lz_is( "necro" ) || isdefined( self.lz_nopact ) || self lz_souls() < level.lz.pactcost )
        return 0;

    if ( self maps\mp\zombies\_zm_laststand::player_is_in_laststand() )
        return 0;

    self lz_add_souls( 0 - level.lz.pactcost );
    self.health = self.maxhealth;
    self.lz_pact_until = gettime() + 3000;
    self iprintlnbold( "^2Pacto: suas almas te salvaram!" );
    return 1;
}

lz_allies( owner )
{
    out = [];
    keep = [];

    foreach ( z in level.lz.allies )
    {
        if ( !isdefined( z ) || !isalive( z ) || isdefined( z.lz_end ) )
            continue;

        keep[keep.size] = z;

        if ( !isdefined( owner ) || isdefined( z.lz_owner ) && z.lz_owner == owner )
            out[out.size] = z;
    }

    level.lz.allies = keep;
    return out;
}

lz_soul_use( id )
{
    if ( !self lz_is( "necro" ) )
    {
        self lz_msg( "escolha a classe Necromante" );
        return;
    }

    if ( id == "pact" )
    {
        if ( isdefined( self.lz_nopact ) )
            self.lz_nopact = undefined;
        else
            self.lz_nopact = 1;

        return;
    }

    if ( !isalive( self ) || self maps\mp\zombies\_zm_laststand::player_is_in_laststand() || level.intermission )
        return;

    if ( id == "wave" )
    {
        if ( self lz_souls() < level.lz.wavecost )
        {
            self lz_msg( "faltam almas" );
            return;
        }

        self lz_add_souls( 0 - level.lz.wavecost );
        level thread lz_boom( self.origin, self, 380, 150 );
        self lz_close_menu();
        return;
    }

    if ( id == "back" )
    {
        foreach ( z in lz_allies( self ) )
        {
            z thread lz_ally_end();
            self lz_add_souls( 4 );
        }

        return;
    }

    self thread lz_summon( id );
}

lz_summon( id )
{
    self endon( "disconnect" );
    g = level.lz.ghouls[id];

    if ( isdefined( self.lz_summoning ) )
        return;

    if ( self lz_souls() < g.cost )
    {
        self lz_msg( "faltam almas" );
        return;
    }

    if ( isdefined( self.isonbus ) && self.isonbus )
    {
        self lz_msg( "desca do onibus primeiro" );
        return;
    }

    mine = lz_allies( self );
    all = lz_allies();

    // o jogo so aguenta cerca de 30 zumbis; os aliados ocupam vagas
    if ( mine.size >= 3 || all.size >= 6 )
    {
        self lz_msg( "limite de aliados: 3" );
        return;
    }

    spawners = [];

    if ( isdefined( level.zombie_spawners ) )
    {
        foreach ( s in level.zombie_spawners )
        {
            if ( isdefined( s ) && isdefined( s.script_forcespawn ) && s.script_forcespawn )
                spawners[spawners.size] = s;
        }
    }

    if ( spawners.size == 0 || getfreeactorcount() < 2 )
    {
        self lz_msg( "zumbis demais agora, tente ja ja" );
        return;
    }

    self.lz_summoning = 1;
    self.lz_last = id;
    spot = self lz_ally_spot();
    z = spawn_zombie( spawners[randomint( spawners.size )], "zombie" );
    self.lz_summoning = undefined;

    if ( !isdefined( z ) )
    {
        self lz_msg( "nao deu, tente de novo" );
        return;
    }

    // marcado antes de o jogo comecar a cuidar dele (isso so acontece no fim do quadro)
    z.lz_owner = self;
    z.lz_kind = g;
    z.ignore_enemy_count = 1;
    z.ignore_round_spawn_failsafe = 1;
    z.ignore_nuke = 1;
    z.ignore_all_poi = 1;
    z.cant_melee = 1;
    z.custom_location = ::lz_ally_nothing;
    level.lz.allies[level.lz.allies.size] = z;
    self lz_add_souls( 0 - g.cost );
    self lz_close_menu();
    z thread lz_ally_think( self, g, spot );
}

// sem o aviso "risen" o jogo nunca manda este zumbi cacar jogadores
lz_ally_nothing()
{
}

lz_ally_spot()
{
    from = self.origin + ( 0, 0, 40 );
    dir = anglestoforward( ( 0, self.angles[1], 0 ) );

    foreach ( k in strtok( "75 -75", " " ) )
    {
        to = from + dir * int( k );

        if ( !bullettracepassed( from, to, 0, self ) )
            continue;

        g = self groundpos( to );

        if ( from[2] - g[2] < 90 )
            return g;
    }

    return self.origin;
}

lz_ally_rises()
{
    if ( !isdefined( level.zombie_spawn_locations ) )
        return 0;

    foreach ( s in level.zombie_spawn_locations )
    {
        if ( isdefined( s.script_noteworthy ) && issubstr( s.script_noteworthy, "riser_location" ) )
            return 1;
    }

    return 0;
}

lz_ally_rise_note()
{
    self endon( "death" );

    for (;;)
    {
        self waittill( "rise_anim", note );

        if ( isdefined( note ) && note == "end" )
        {
            self notify( "lz_up" );
            return;
        }
    }
}

lz_ally_rise_max()
{
    self endon( "death" );
    wait 4;
    self notify( "lz_up" );
}

lz_ally_think( owner, g, spot )
{
    self endon( "death" );
    self ghost();

    for ( i = 0; i < 40 && !isdefined( self.zombie_init_done ); i++ )
        wait 0.05;

    self notify( "stop_find_flesh" );
    self notify( "zombie_acquire_enemy" );
    self.ignoreall = 1;
    self.ignoreme = 1;
    self.no_powerups = 1;
    self.deathpoints_already_given = 1;
    self.no_gib = 1;
    self.goalradius = 32;
    self disableaimassist();
    self set_zombie_run_cycle( g.speed );
    self forceteleport( spot, owner.angles );

    if ( isdefined( level._effect["poltergeist"] ) )
        playfx( level._effect["poltergeist"], spot );

    wait 0.05;
    self show();
    self.create_eyes = 1;

    if ( lz_ally_rises() )
    {
        self thread lz_ally_rise_note();
        self thread lz_ally_rise_max();
        self animscripted( self.origin, owner.angles, "zm_rise", 2 );
        self waittill( "lz_up" );
        self stopanimscripted();
    }

    fx = level._effect["powerup_on"];

    if ( isdefined( level._effect[g.fx] ) )
        fx = level._effect[g.fx];

    ent = spawn( "script_model", self.origin + ( 0, 0, 4 ) );
    ent setmodel( "tag_origin" );
    ent linkto( self );
    self.lz_light = ent;
    level thread lz_ally_guard( self, ent );
    wait 0.1;
    playfxontag( fx, ent, "tag_origin" );
    until = gettime() + g.life * 1000;

    if ( g.id == "bait" )
    {
        self lz_ally_bait( owner, g );
        return;
    }

    ready = 0;
    beat = 0;

    while ( gettime() < until && isdefined( owner ) && owner lz_is( "necro" ) && !level.intermission )
    {
        wait 0.2;
        beat++;

        if ( !isdefined( owner ) )
            break;

        // ficou para tras (porta, onibus, teleporte): volta para perto do dono
        if ( distancesquared( self.origin, owner.origin ) > 2250000 && isalive( owner ) && !( isdefined( owner.isonbus ) && owner.isonbus ) )
        {
            self forceteleport( owner lz_ally_spot(), owner.angles );
            wait 0.1;
            continue;
        }

        if ( g.id == "healer" && self lz_ally_heal( owner, beat ) )
            continue;

        foe = self lz_ally_foe( owner );

        if ( !isdefined( foe ) )
        {
            if ( distancesquared( self.origin, owner.origin ) > 16900 )
                self setgoalpos( owner.origin );
            else
                self setgoalpos( self.origin );

            continue;
        }

        if ( distancesquared( self.origin, foe.origin ) > 5625 )
        {
            self setgoalpos( foe.origin );
            continue;
        }

        if ( g.id == "bomb" )
        {
            level thread lz_boom( self.origin, owner, 230, g.dmg );
            break;
        }

        if ( gettime() < ready )
            continue;

        self lz_ally_hit( owner, g, foe );
        ready = gettime() + int( g.delay * 1000 );
    }

    self thread lz_ally_end();
}

lz_foe_ok( z )
{
    if ( !isdefined( z ) || !isalive( z ) || isdefined( z.lz_owner ) )
        return 0;

    if ( isdefined( z.animname ) && z.animname != "zombie" )
        return 1;

    // quem ainda esta atras da janela nao da para alcancar
    return isdefined( z.completed_emerging_into_playable_area ) && z.completed_emerging_into_playable_area;
}

lz_ally_foe( owner )
{
    best = undefined;
    near = 0;

    foreach ( z in get_round_enemy_array() )
    {
        if ( !lz_foe_ok( z ) || distancesquared( z.origin, owner.origin ) > 1440000 )
            continue;

        d = distancesquared( z.origin, self.origin );

        // continua no mesmo alvo, a nao ser que apareca outro bem mais perto
        if ( isdefined( self.lz_foe ) && self.lz_foe == z )
            d = d / 2;

        if ( !isdefined( best ) || d < near )
        {
            best = z;
            near = d;
        }
    }

    self.lz_foe = best;
    return best;
}

lz_ally_hit( owner, g, foe )
{
    dir = vectortoangles( foe.origin - self.origin );
    self animscripted( self.origin, ( 0, dir[1], 0 ), "zm_run_melee" );
    wait 0.35;

    if ( isdefined( owner ) )
    {
        dmg = int( level.zombie_health * g.dmg / 100 );

        if ( g.id == "brute" )
        {
            foreach ( z in get_round_enemy_array() )
            {
                if ( lz_foe_ok( z ) && distancesquared( z.origin, self.origin ) < 19600 )
                    lz_strike( z, owner, dmg );
            }
        }
        else if ( lz_foe_ok( foe ) && distancesquared( foe.origin, self.origin ) < 12100 )
            lz_strike( foe, owner, dmg );
    }

    wait 0.35;
    self stopanimscripted();
}

lz_strike( z, owner, dmg )
{
    z.lz_byally = 1;
    z dodamage( lz_max( 1, dmg ), z.origin, owner );

    if ( isdefined( z ) && isalive( z ) )
        z.lz_byally = undefined;
}

lz_boom( pos, owner, radius, pct )
{
    if ( isdefined( level._effect["def_explosion"] ) )
        playfx( level._effect["def_explosion"], pos );
    else if ( isdefined( level._effect["poltergeist"] ) )
        playfx( level._effect["poltergeist"], pos );

    playsoundatposition( "zmb_hellhound_explode", pos );
    earthquake( 0.4, 0.6, pos, 600 );
    dmg = int( level.zombie_health * pct / 100 );
    n = 0;

    foreach ( z in get_round_enemy_array() )
    {
        if ( !isdefined( owner ) || !lz_foe_ok( z ) || distancesquared( z.origin, pos ) > radius * radius )
            continue;

        lz_strike( z, owner, dmg );
        n++;

        if ( n % 4 == 0 )
            wait 0.05;
    }
}

// cura quem esta perto e corre para levantar quem caiu
lz_ally_heal( owner, beat )
{
    down = undefined;

    foreach ( p in get_players() )
    {
        if ( p maps\mp\zombies\_zm_laststand::player_is_in_laststand() )
        {
            if ( isdefined( p.revivetrigger ) && distancesquared( p.origin, owner.origin ) < 2250000 )
                down = p;
        }
        else if ( beat % 5 == 0 && distancesquared( p.origin, self.origin ) < 90000 )
            p lz_heal( 10 );
    }

    if ( !isdefined( down ) )
    {
        self.lz_help = undefined;
        return 0;
    }

    if ( distancesquared( down.origin, self.origin ) > 8100 )
    {
        self setgoalpos( down.origin );
        self.lz_help = undefined;
        return 1;
    }

    self setgoalpos( self.origin );

    if ( !isdefined( self.lz_help ) )
        self.lz_help = gettime() + 2500;

    if ( gettime() >= self.lz_help )
    {
        self.lz_help = undefined;
        down thread maps\mp\zombies\_zm_laststand::auto_revive( owner );
        wait 1;
    }

    return 1;
}

// parado, chama os zumbis (igual ao macaco do jogo) e explode no fim
lz_ally_bait( owner, g )
{
    self setgoalpos( self.origin );
    poi = spawn( "script_origin", self.origin );
    self.lz_poi = poi;
    poi create_zombie_point_of_interest( 1200, 30, 10000 );
    level thread lz_ally_guard( self, poi );
    until = gettime() + g.life * 1000;

    while ( gettime() < until && isdefined( owner ) && owner lz_is( "necro" ) && !level.intermission )
        wait 0.2;

    level thread lz_boom( self.origin, owner, 260, g.dmg );
    self thread lz_ally_end();
}

// a luz e a isca somem junto com o aliado, seja qual for o motivo
lz_ally_guard( z, ent )
{
    while ( isdefined( z ) && isalive( z ) )
        wait 0.1;

    if ( isdefined( ent ) )
        ent delete();
}

lz_ally_end()
{
    if ( isdefined( self.lz_end ) || !isalive( self ) )
        return;

    self.lz_end = 1;
    self.marked_for_death = 1;

    if ( isdefined( level._effect["poltergeist"] ) )
        playfx( level._effect["poltergeist"], self.origin );

    self dodamage( self.health + 666, self.origin );
}

lz_soul_items()
{
    lz_menu( "necro", "NECROMANTE" );
    lz_item( "soul", "Servo: luta do seu lado", "servant", 8 );
    lz_item( "soul", "Corredor: rapido, bate sem parar", "runner", 12 );
    lz_item( "soul", "Explosivo: corre e explode", "bomb", 12 );
    lz_item( "soul", "Isca: atrai todos e explode", "bait", 15 );
    lz_item( "soul", "Curandeiro: cura e levanta", "healer", 20 );
    lz_item( "soul", "Brutamontes: acerta varios", "brute", 25 );
    lz_item( "soul", "Onda de almas em volta de mim", "wave", 20 );
    lz_item( "soul", "Pacto: 40 almas te salvam", "pact" );
    lz_item( "soul", "Dispensar aliados (+4 cada)", "back" );
}

lz_shop_items()
{
    lz_menu( "class", "CLASSES" );

    foreach ( id in strtok( "shooter strong fast trader medic vampire necro", " " ) )
        lz_item( "class", level.lz.classes[id].label, id );

    lz_item( "myaura", "Mostrar minha aura" );
    lz_menu( "ups", "UPGRADES" );

    foreach ( id in strtok( "gun melee attack speed sprint jump hp regen revive money", " " ) )
        lz_item( "up", level.lz.ups[id].label, id );

    lz_soul_items();
    lz_bank_items();
    // tela inicial de quem nao e o dono da partida
    lz_menu( "shop", "LEVE ZOMBIES" );
    lz_item( "sub", "Escolher classe", "class" );
    lz_item( "sub", "Necromante: usar almas", "necro" );
    lz_item( "sub", "Comprar upgrades", "ups" );
    lz_item( "sub", "Banco", "bank" );
    lz_bus_items();
}

// ---------------------------------------------------------------- menus

lz_menu( id, title )
{
    m = spawnstruct();
    m.id = id;
    m.title = title;
    m.items = [];
    level.lz.menus[id] = m;
    level.lz.build = m;
}

lz_item( type, label, a, b )
{
    it = spawnstruct();
    it.type = type;
    it.label = label;
    it.a = a;
    it.b = b;
    m = level.lz.build;
    m.items[m.items.size] = it;
}

lz_opts( ids )
{
    list = strtok( ids, " " );

    foreach ( id in list )
        lz_item( "opt", level.lz.opt[id].label, id );
}

lz_build_menus()
{
    level.lz.menus = [];
    level.lz.perks = lz_find_perks();

    lz_shop_items();

    lz_menu( "main", "LEVE ZOMBIES" );
    lz_item( "sub", "Escolher classe", "class" );
    lz_item( "sub", "Necromante: usar almas", "necro" );
    lz_item( "sub", "Comprar upgrades", "ups" );
    lz_item( "sub", "Banco", "bank" );
    lz_bus_items();
    lz_item( "sub", "Perfis prontos", "prof" );
    lz_item( "sub", "Jogador", "player" );
    lz_item( "sub", "Armas e dano", "gun" );
    lz_item( "sub", "Dinheiro", "money" );
    lz_item( "sub", "Perks", "perk" );
    lz_item( "sub", "Zumbis e rounds", "zombie" );
    lz_item( "sub", "Mapa e nevoa", "map" );
    lz_item( "sub", "Soltar power-up", "drop" );
    lz_item( "sub", "Teleporte e voo", "tele" );
    lz_opts( "aura who" );

    lz_menu( "prof", "PERFIS PRONTOS" );
    lz_item( "act", "Relax (so mais facil)", "profile", 1 );
    lz_item( "act", "Super (bem forte)", "profile", 2 );
    lz_item( "act", "Deus (sem limites)", "profile", 3 );
    lz_item( "act", "Jogo original", "profile", 0 );

    lz_menu( "player", "JOGADOR" );
    lz_opts( "god save hp taken regen speed jump grav sprint nofall ignore third fov" );
    lz_item( "act", "Encher vida agora", "heal" );
    lz_item( "act", "Levantar quem caiu", "revive" );

    lz_menu( "gun", "ARMAS E DANO" );
    lz_opts( "dmg melee head onehit ammo" );
    lz_item( "sub", "Pegar uma arma", "guns" );
    lz_item( "act", "Melhorar arma da mao", "pap" );
    lz_item( "act", "Encher municao", "fill" );

    lz_menu( "guns", "PEGAR ARMA" );
    lz_weapon_items();

    lz_menu( "money", "DINHEIRO" );
    lz_opts( "points money" );
    lz_item( "act", "Ganhar 1000", "money", 1000 );
    lz_item( "act", "Ganhar 5000", "money", 5000 );
    lz_item( "act", "Ganhar 20000", "money", 20000 );
    lz_item( "act", "Zerar dinheiro", "zero" );

    lz_menu( "perk", "PERKS" );

    foreach ( p in level.lz.perks )
        lz_item( "perk", lz_perk_name( p ), p );

    lz_item( "act", "Pegar todos", "perks" );
    lz_item( "act", "Tirar todos", "noperks" );
    lz_opts( "allperks keep plimit cola dtap" );

    lz_menu( "zombie", "ZUMBIS E ROUNDS" );
    lz_opts( "zhp zspeed zqty freeze counter" );
    lz_item( "act", "Matar todos agora", "kill" );
    lz_item( "act", "Pular 1 round", "round", 1 );
    lz_item( "act", "Pular 5 rounds", "round", 5 );
    lz_item( "act", "Pular 10 rounds", "round", 10 );
    lz_item( "act", "Voltar 5 rounds", "round", -5 );

    lz_menu( "map", "MAPA E NEVOA" );
    lz_opts( "nodenizen nofog box boxstay drops time" );

    if ( isdefined( level.the_bus ) )
        lz_opts( "bus" );

    lz_item( "act", "Abrir todas as portas", "doors" );
    lz_item( "act", "Ligar energia", "power" );

    lz_menu( "drop", "SOLTAR POWER-UP" );
    lz_drop( "full_ammo", "Municao maxima" );
    lz_drop( "insta_kill", "Morte instantanea" );
    lz_drop( "double_points", "Pontos em dobro" );
    lz_drop( "nuke", "Bomba nuclear" );
    lz_drop( "carpenter", "Carpinteiro" );
    lz_drop( "fire_sale", "Liquidacao da caixa" );
    lz_drop( "free_perk", "Perk gratis" );
    lz_drop( "minigun", "Metralhadora" );
    lz_drop( "zombie_blood", "Sangue de zumbi" );

    lz_menu( "tele", "TELEPORTE E VOO" );
    lz_item( "act", "Salvar este lugar", "savepos" );
    lz_item( "act", "Ir para o lugar salvo", "loadpos" );
    lz_item( "act", "Trazer os amigos", "bring" );
    lz_item( "act", "Voar (liga e desliga)", "fly" );
}

// so entra o que o mapa atual tem
lz_drop( id, label )
{
    if ( isdefined( level.zombie_powerups ) && isdefined( level.zombie_powerups[id] ) )
        lz_item( "act", label, "powerup", id );
}

lz_weapon_items()
{
    lz_weapon_names();
    keys = getarraykeys( level.zombie_weapons );

    // as mais procuradas primeiro
    first = strtok( "ray_gun_zm raygun_mark2_zm blundergat_zm slipgun_zm slowgun_zm hamr_zm rpd_zm lsat_zm mg08_zm galil_zm an94_zm scar_zm cymbal_monkey_zm", " " );

    foreach ( w in first )
    {
        if ( isinarray( keys, w ) )
            lz_item( "act", lz_weapon_name( w ), "weapon", w );
    }

    foreach ( w in keys )
    {
        if ( isinarray( first, w ) || !isdefined( level.lz.wname[w] ) )
            continue;

        lz_item( "act", lz_weapon_name( w ), "weapon", w );
    }
}

lz_weapon_name( w )
{
    if ( isdefined( level.lz.wname[w] ) )
        return level.lz.wname[w];

    return w;
}

// lista fechada: armas de missao (cajados, jet gun, escudo) ficam de fora porque travam a missao
lz_weapon_names()
{
    level.lz.wname = [];
    s = "ray_gun_zm=Ray Gun,raygun_mark2_zm=Ray Gun Mark 2,blundergat_zm=Blundergat,slipgun_zm=Sliquifier,slowgun_zm=Paralyzer,cymbal_monkey_zm=Macaco,emp_grenade_zm=Granada EMP,sticky_grenade_zm=Semtex,claymore_zm=Claymore";
    s2 = "hamr_zm=HAMR,rpd_zm=RPD,lsat_zm=LSAT,mg08_zm=MG08,galil_zm=Galil,an94_zm=AN-94,scar_zm=SCAR-H,ak47_zm=AK-47,m16_zm=M16,xm8_zm=M8A1,tar21_zm=MTAR,type95_zm=Type 25,fnfal_zm=FAL,m14_zm=M14,saritch_zm=SMR,mp44_zm=STG-44";
    s3 = "ak74u_zm=AK74u,mp5k_zm=MP5,pdw57_zm=PDW-57,qcw05_zm=Chicom,thompson_zm=Thompson,uzi_zm=Uzi,mp40_zm=MP-40,evoskorpion_zm=Skorpion,870mcs_zm=Remington 870,rottweil72_zm=Olympia,saiga12_zm=S12,srm1216_zm=M1216,ksg_zm=KSG";
    s4 = "dsr50_zm=DSR 50,barretm82_zm=Barrett M82,ballista_zm=Ballista,svu_zm=SVU,usrpg_zm=RPG,m32_zm=War Machine,m1911_zm=M1911,python_zm=Python,judge_zm=Executioner,kard_zm=KAP-40,fiveseven_zm=Five-Seven,fivesevendw_zm=Five-Seven dupla,beretta93r_zm=B23R,rnma_zm=Remington Army,c96_zm=Mauser C96,knife_ballistic_zm=Faca balistica";
    lz_add_names( s );
    lz_add_names( s2 );
    lz_add_names( s3 );
    lz_add_names( s4 );
}

lz_add_names( list )
{
    foreach ( pair in strtok( list, "," ) )
    {
        kv = strtok( pair, "=" );
        level.lz.wname[kv[0]] = kv[1];
    }
}

// ---------------------------------------------------------------- tela do menu

lz_hud( x, y, scale, sort )
{
    h = newclienthudelem( self );
    h.horzalign = "user_left";
    h.vertalign = "user_top";
    h.alignx = "left";
    h.aligny = "top";
    h.x = x;
    h.y = y;
    h.font = "default";
    h.fontscale = scale;
    h.sort = sort;
    h.foreground = 1;
    h.hidewheninmenu = 1;
    h.archived = 0;
    h.alpha = 1;
    h.color = ( 1, 1, 1 );
    return h;
}

// 7 linhas: cabe em tela dividida e fica longe do limite de elementos do jogo
lz_open_menu()
{
    self.lz_open = 1;
    self.lz_cur = level.lz.menus["shop"];

    if ( self ishost() )
        self.lz_cur = level.lz.menus["main"];

    // posicao na lista e de cada jogador
    self.lz_ci = [];
    self.lz_ti = [];
    self.lz_path = [];
    self.lz_rows = [];
    self.lz_vals = [];
    self.lz_bg = self lz_hud( 10, 40, 1, 1 );
    self.lz_bg.color = ( 0, 0, 0 );
    self.lz_bg.alpha = 0.75;
    self.lz_bg setshader( "white", 275, 164 );
    self.lz_bar = self lz_hud( 10, 64, 1, 2 );
    self.lz_bar.color = ( 0.9, 0.4, 0 );
    self.lz_bar.alpha = 0.7;
    self.lz_bar setshader( "white", 275, 17 );
    self.lz_title = self lz_hud( 18, 43, 1.5, 3 );
    self.lz_title.color = ( 1, 0.6, 0.1 );
    self.lz_hint = self lz_hud( 18, 187, 1, 3 );

    for ( i = 0; i < 7; i++ )
    {
        self.lz_rows[i] = self lz_hud( 18, 64 + i * 17, 1.2, 3 );
        self.lz_vals[i] = self lz_hud( 277, 64 + i * 17, 1.2, 3 );
        self.lz_vals[i].alignx = "right";
        self.lz_vals[i].color = ( 0.5, 1, 0.5 );
    }

    self lz_draw();
}

lz_close_menu()
{
    self.lz_open = 0;

    if ( !isdefined( self.lz_bg ) )
        return;

    self.lz_bg destroy();
    self.lz_bar destroy();
    self.lz_title destroy();
    self.lz_hint destroy();

    for ( i = 0; i < 7; i++ )
    {
        self.lz_rows[i] destroy();
        self.lz_vals[i] destroy();
    }

    self.lz_bg = undefined;
}

// cada texto diferente ocupa uma vaga fixa no jogo; depois de 70 o mod limpa tudo e redesenha
lz_text( h, text )
{
    if ( isdefined( h.lz_t ) && h.lz_t == text )
        return;

    h settext( text );
    h.lz_t = text;
    h.lz_n = undefined;

    if ( !isdefined( level.lz.seen["t" + text] ) )
    {
        level.lz.seen["t" + text] = 1;
        level.lz.seen_n++;
    }
}

lz_number( h, n )
{
    if ( isdefined( h.lz_n ) && h.lz_n == n )
        return;

    h setvalue( n );
    h.lz_n = n;
    h.lz_t = undefined;
}

lz_forget( h )
{
    h.lz_t = undefined;
    h.lz_n = undefined;
}

lz_pos( m )
{
    if ( isdefined( self.lz_ci[m.id] ) )
        return self.lz_ci[m.id];

    return 0;
}

// a limpeza apaga o texto de todos os jogadores, entao todos precisam redesenhar
lz_purge()
{
    level.lz.anchor clearalltextafterhudelem();
    level.lz.seen = [];
    level.lz.seen_n = 0;

    foreach ( p in get_players() )
    {
        if ( isdefined( p.lz_chud ) )
        {
            lz_forget( p.lz_chud );
            lz_text( p.lz_chud, p.lz_class.name );
        }

        if ( isdefined( p.lz_shud ) )
        {
            lz_forget( p.lz_shud );
            p lz_soul_hud();
        }

        if ( !isdefined( p.lz_bg ) )
            continue;

        lz_forget( p.lz_title );
        lz_forget( p.lz_hint );

        for ( i = 0; i < 7; i++ )
        {
            lz_forget( p.lz_rows[i] );
            lz_forget( p.lz_vals[i] );
        }
    }
}

lz_draw()
{
    if ( level.lz.seen_n > 28 )
        lz_purge();

    m = self.lz_cur;
    cur = self lz_pos( m );
    top = 0;

    if ( isdefined( self.lz_ti[m.id] ) )
        top = self.lz_ti[m.id];

    if ( cur < top )
        top = cur;

    if ( cur > top + 6 )
        top = cur - 6;

    self.lz_ti[m.id] = top;
    lz_text( self.lz_title, m.title );
    lz_text( self.lz_hint, "[{+actionslot 1}][{+actionslot 2}] mover  [{+actionslot 3}][{+actionslot 4}] mudar  [{+gostand}] ok  [{+melee}] voltar" );
    self.lz_bar.y = 64 + ( cur - top ) * 17;

    for ( i = 0; i < 7; i++ )
    {
        it = m.items[top + i];

        if ( !isdefined( it ) )
        {
            lz_text( self.lz_rows[i], "" );
            lz_text( self.lz_vals[i], "" );
            continue;
        }

        lz_text( self.lz_rows[i], it.label );

        if ( it.type == "opt" )
        {
            o = level.lz.opt[it.a];

            if ( isdefined( o.texts ) )
                lz_text( self.lz_vals[i], o.texts[o.idx] );
            else
                lz_number( self.lz_vals[i], o.vals[o.idx] );
        }
        else if ( it.type == "perk" )
        {
            if ( self hasperk( it.a ) )
                lz_text( self.lz_vals[i], "SIM" );
            else
                lz_text( self.lz_vals[i], "NAO" );
        }
        else if ( it.type == "up" )
        {
            n = self lz_level( it.a );
            max = level.lz.ups[it.a].max;

            if ( n >= max )
                lz_text( self.lz_vals[i], "MAXIMO" );
            else
                lz_text( self.lz_vals[i], n + "/" + max + "   $" + level.lz.price[n] );
        }
        else if ( it.type == "bank" )
            lz_number( self.lz_vals[i], self.account_value * 1000 );
        else if ( it.type == "digit" )
        {
            if ( it.a > 0 )
                lz_number( self.lz_vals[i], self lz_bank_digit( it.a ) );
            else
                lz_number( self.lz_vals[i], 1000 * lz_bank_fit( self lz_bank_digit( 100 ) * 100 + self lz_bank_digit( 10 ) * 10 + self lz_bank_digit( 1 ) ) );
        }
        else if ( it.type == "class" )
        {
            if ( !isdefined( self.lz_class ) )
                lz_text( self.lz_vals[i], "GRATIS" );
            else if ( self.lz_class.id == it.a )
                lz_text( self.lz_vals[i], "SUA CLASSE" );
            else
                lz_text( self.lz_vals[i], "$" + level.lz.classprice );
        }
        else if ( it.type == "soul" )
        {
            if ( isdefined( it.b ) )
                lz_text( self.lz_vals[i], it.b + " almas" );
            else if ( it.a == "back" )
                lz_text( self.lz_vals[i], "" );
            else if ( isdefined( self.lz_nopact ) )
                lz_text( self.lz_vals[i], "NAO" );
            else
                lz_text( self.lz_vals[i], "SIM" );
        }
        else if ( it.type == "myaura" )
        {
            if ( isdefined( self.lz_noaura ) )
                lz_text( self.lz_vals[i], "NAO" );
            else
                lz_text( self.lz_vals[i], "SIM" );
        }
        else if ( it.type == "sub" )
            lz_text( self.lz_vals[i], ">" );
        else
            lz_text( self.lz_vals[i], "" );
    }
}

lz_close_on_end()
{
    self endon( "disconnect" );
    level waittill( "end_game" );
    self lz_close_menu();
}

lz_menu_loop()
{
    self endon( "disconnect" );
    level endon( "end_game" );
    self.lz_open = 0;
    self thread lz_close_on_end();
    redraw = 0;

    for (;;)
    {
        wait 0.05;

        if ( !self.lz_open )
        {
            if ( self adsbuttonpressed() && self meleebuttonpressed() )
            {
                self lz_open_menu();

                while ( self meleebuttonpressed() )
                    wait 0.05;
            }
            else if ( self lz_is( "necro" ) && self adsbuttonpressed() && self actionslottwobuttonpressed() )
            {
                if ( !isdefined( self.lz_last ) )
                    self.lz_last = "servant";

                self lz_soul_use( self.lz_last );

                while ( self actionslottwobuttonpressed() )
                    wait 0.05;
            }

            continue;
        }

        m = self.lz_cur;
        cur = self lz_pos( m );
        it = m.items[cur];
        step = self lz_step();

        if ( step == 1 || step == -1 )
        {
            cur = cur + step;

            if ( cur < 0 )
                cur = m.items.size - 1;

            if ( cur >= m.items.size )
                cur = 0;

            self.lz_ci[m.id] = cur;
            self lz_draw();
        }
        else if ( step == 2 || step == -2 )
        {
            self lz_side( it, step / 2 );
            self lz_draw();
        }
        else if ( self jumpbuttonpressed() )
        {
            self lz_select( it );

            if ( self.lz_open )
                self lz_draw();

            while ( self jumpbuttonpressed() )
                wait 0.05;
        }
        else if ( self meleebuttonpressed() )
        {
            if ( self.lz_path.size > 0 )
            {
                last = self.lz_path.size - 1;
                self.lz_cur = self.lz_path[last];
                self.lz_path[last] = undefined;
                self lz_draw();
            }
            else
                self lz_close_menu();

            while ( self meleebuttonpressed() )
                wait 0.05;
        }
        else
        {
            // mantem SIM/NAO dos perks em dia
            redraw++;

            if ( redraw % 10 == 0 )
                self lz_draw();
        }
    }
}

// direcional com repeticao ao segurar: 1/-1 cima e baixo, 2/-2 esquerda e direita
lz_step()
{
    dir = 0;

    if ( self actionslotonebuttonpressed() )
        dir = -1;
    else if ( self actionslottwobuttonpressed() )
        dir = 1;
    else if ( self actionslotthreebuttonpressed() )
        dir = -2;
    else if ( self actionslotfourbuttonpressed() )
        dir = 2;

    if ( dir == 0 )
    {
        self.lz_held = 0;
        return 0;
    }

    if ( !isdefined( self.lz_held ) )
        self.lz_held = 0;

    self.lz_held++;

    if ( self.lz_held == 1 || self.lz_held > 8 && self.lz_held % 2 == 0 )
        return dir;

    return 0;
}

lz_side( it, dir )
{
    if ( it.type == "perk" )
    {
        self lz_perk_flip( it.a );
        return;
    }

    if ( it.type == "digit" && it.a > 0 )
    {
        self lz_bank_turn( it.a, dir );
        return;
    }

    if ( it.type != "opt" )
        return;

    o = level.lz.opt[it.a];
    n = o.idx + dir;

    if ( o.vals.size == 2 )
        n = 1 - o.idx;

    if ( n < 0 || n >= o.vals.size )
        return;

    o.idx = n;
    lz_changed();
}

lz_select( it )
{
    if ( it.type == "sub" )
    {
        next = level.lz.menus[it.a];

        if ( next.items.size == 0 )
            return;

        self.lz_path[self.lz_path.size] = self.lz_cur;
        self.lz_cur = next;
        return;
    }

    if ( it.type == "up" )
    {
        self lz_buy( it.a );
        return;
    }

    if ( it.type == "class" )
    {
        self lz_pick_class( it.a );
        return;
    }

    if ( it.type == "soul" )
    {
        self lz_soul_use( it.a );
        return;
    }

    if ( it.type == "myaura" )
    {
        if ( isdefined( self.lz_noaura ) )
            self.lz_noaura = undefined;
        else
            self.lz_noaura = 1;

        return;
    }

    if ( it.type == "act" )
    {
        self lz_do( it.a, it.b );
        return;
    }

    if ( it.type == "opt" )
    {
        o = level.lz.opt[it.a];

        // no A a opcao da a volta, para nunca travar no fim da lista
        if ( o.idx == o.vals.size - 1 )
        {
            o.idx = 0;
            lz_changed();
            return;
        }
    }

    self lz_side( it, 1 );
}
