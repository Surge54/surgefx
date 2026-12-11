addon.name = 'surgefx';
addon.author    = 'Surge54';
addon.version   = '1.0';
addon.desc      = 'Purely cosmetic addon that customizes the local Spirit Surge animation.';

require('common');

-- Configuration
local SPIRIT_SURGE_PARAM_ID = 29; -- Action Param ID for Spirit Surge
local TARGET_ANIMATION_ID   = 97; -- Local animation ID to display (97 = classic blue light effect)
local tracked_wyvern_id = nil;
local tracked_wyvern_index = nil;
local surge_expire_time = 0;
local surge_fired = false;
local injecting = false;
local surge_time = 0;
local surge_start_time = 0;
--[[
    Reads an arbitrary bit-packed integer from a raw packet string.
--]]
local function read_bits(data, bit_offset, bit_len)
    local val = 0;
    for i = 0, bit_len - 1 do
        local byte_idx = math.floor((bit_offset + i) / 8) + 1;
        local bit_idx  = (bit_offset + i) % 8;
        local byte_val = string.byte(data, byte_idx) or 0;
        if bit.band(bit.rshift(byte_val, bit_idx), 1) == 1 then
            val = bit.bor(val, bit.lshift(1, i));
        end
    end
    return val;
end

--[[
    Writes an arbitrary bit-packed integer into a raw packet string and returns the modified copy.
--]]
local function write_bits(data, bit_offset, bit_len, new_val, len)
    local bytes = { string.byte(data, 1, len) };
    for i = 0, bit_len - 1 do
        local byte_idx = math.floor((bit_offset + i) / 8) + 1;
        if (byte_idx <= len) then
            local bit_idx = (bit_offset + i) % 8;
            local bit_set = bit.band(bit.rshift(new_val, i), 1);
            local cur     = bytes[byte_idx] or 0;
            if bit_set == 1 then
                bytes[byte_idx] = bit.bor(cur, bit.lshift(1, bit_idx));
            else
                bytes[byte_idx] = bit.band(cur, bit.bnot(bit.lshift(1, bit_idx)));
            end
        end
    end
    return string.char(unpack(bytes));
end


--[[
    Slash command handler: /surgefx <animation_id>
    Allows updating the local Spirit Surge animation ID in-game.
--]]
ashita.events.register('command', 'surgefx_command', function(e)
    local args = e.command:args();
    if (#args == 0 or args[1]:lower() ~= '/surgefx') then
        return;
    end
    e.blocked = true;

    if (args[2] ~= nil) then
        local num = tonumber(args[2]);
        if (num ~= nil and num >= 0 and num <= 4095) then
            TARGET_ANIMATION_ID = num;
            print(string.format('[surgefx] Set Spirit Surge animation ID to: %d', TARGET_ANIMATION_ID));
        else
            print('[surgefx] Usage: /surgefx <animation_id> (0 - 4095)');
        end
    end
end);

ashita.events.register('packet_in', 'surgefx_packet_in', function(e)
    if (e.id == 0x00A) then
        tracked_wyvern_id = nil;
        tracked_wyvern_index = nil;
        surge_fired = false;
        return;
    end

    local party = AshitaCore:GetMemoryManager():GetParty();
    local ent   = AshitaCore:GetMemoryManager():GetEntity();
    if (party == nil or ent == nil) then
        return;
    end

    local p_ent = GetPlayerEntity();
    if (p_ent ~= nil and p_ent.PetTargetIndex ~= nil and p_ent.PetTargetIndex > 0 and not surge_fired) then
        local cur_pet = ent:GetServerId(p_ent.PetTargetIndex);
        if (cur_pet ~= nil and cur_pet > 0) then
            tracked_wyvern_id = cur_pet;
            tracked_wyvern_index = p_ent.PetTargetIndex;
        end
    end

    if (e.id == 0x00E and tracked_wyvern_id ~= nil and surge_fired and os.clock() <= surge_expire_time) then
        local npc_id = struct.unpack('I4', e.data, 5);
        if (npc_id == tracked_wyvern_id) then
            e.blocked = true;
        end
        return;
    end

    if (e.id ~= 0x028) then
        return;
    end
	
	    if (read_bits(e.data, 186, 5) == 0x08 and read_bits(e.data, 86, 16) == SPIRIT_SURGE_PARAM_ID) then
        return;
    end

    local my_server_id = party:GetMemberServerId(0);
    local actor_id     = struct.unpack('I4', e.data, 6);
    local category     = read_bits(e.data, 82, 4);
    local param        = read_bits(e.data, 86, 16);

    if (actor_id == tracked_wyvern_id and category ~= 1 and (param == SPIRIT_SURGE_PARAM_ID or surge_fired)) then
        e.blocked = true;
        return;
    end

    if (actor_id ~= my_server_id) then
        return;
    end

    if (surge_fired and (os.clock() - surge_time) < 1.5 and category ~= 1) then
        e.blocked = true;
        return;
    end



	local category = read_bits(e.data, 82, 4);
    local param    = read_bits(e.data, 86, 16);

        if (category ~= 1 and param == SPIRIT_SURGE_PARAM_ID) then
        if (surge_fired) then
        return;
        end
        surge_expire_time = os.clock() + 3.0;
        surge_time = os.clock();
        surge_fired = true;




		local base = string.rep('\0', 36);
        base = write_bits(base, 0, 9, 0x028, 36);
        base = write_bits(base, 9, 7, 18, 36);
        base = write_bits(base, 40, 32, my_server_id, 36);
		base = write_bits(base, 72, 10, 1, 36);
        base = write_bits(base, 82, 4, 6, 36);
        base = write_bits(base, 86, 16, SPIRIT_SURGE_PARAM_ID, 36);
		base = write_bits(base, 150, 32, my_server_id, 36);
        base = write_bits(base, 182, 4, 1, 36);
        base = write_bits(base, 186, 5, 0x08, 36);
        base = write_bits(base, 191, 12, TARGET_ANIMATION_ID, 36);
        base = write_bits(base, 213, 14, SPIRIT_SURGE_PARAM_ID, 36);
        base = write_bits(base, 227, 10, 100, 36);
		e.blocked = true;
		base = write_bits(base, 227, 10, 0, 36)
        local pkt_tbl   = { string.byte(base, 1, 36) };
        local actor_str = party:GetMemberName(0) or 'Player';
        ashita.tasks.once(0.10, function()
            AshitaCore:GetPacketManager():AddIncomingPacket(0x028, pkt_tbl);
                        local sl_dir = string.format('%sconfig\\addons\\simplelog', AshitaCore:GetInstallPath());
            if (ashita.fs.exists(sl_dir)) then
                                AshitaCore:GetChatManager():AddChatMessage(101, false, string.format('\x1F\x01[\x1F\xD7%s\x1F\x01] \x1F\xD2Spirit Surge\x1F\x01 \x81\xA8 \x1F\xD7%s\x1F\x01', actor_str, actor_str));
            else
                AshitaCore:GetChatManager():AddChatMessage(101, false, string.format('%s uses Spirit Surge.', actor_str));
            end
        end);








                local wyvern_id  = tracked_wyvern_id;
        local wyvern_idx = tracked_wyvern_index or 0;
        ashita.tasks.once(0.8, function()
            if (wyvern_id ~= nil and wyvern_idx > 0) then
                local pkt = struct.pack('HHI4HBBBB', 0x00E + 0x0A00, 0x0000, wyvern_id, wyvern_idx, 0x20, 0, 0, 0);
                AshitaCore:GetPacketManager():AddIncomingPacket(0x00E, pkt:totable());
            end
            surge_fired = false;
        end);
    end
end);
