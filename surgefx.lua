addon.name      = 'surgefx';
addon.author    = 'Surge54';
addon.version   = '1.0';
addon.desc      = 'Purely cosmetic addon that customizes the local Spirit Surge animation.';

require('common');

-- Configuration
local SPIRIT_SURGE_PARAM_ID = 29; -- Action Param ID for Spirit Surge
local TARGET_ANIMATION_ID   = 97; -- Local animation ID to display (97 = classic blue light effect)
local tracked_wyvern_id = nil;
local surge_expire_time = 0;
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
local function write_bits(data, bit_offset, bit_len, new_val)
    local bytes = { string.byte(data, 1, #data) };
    for i = 0, bit_len - 1 do
        local byte_idx = math.floor((bit_offset + i) / 8) + 1;
        local bit_idx  = (bit_offset + i) % 8;
        local bit_set  = bit.band(bit.rshift(new_val, i), 1);
        if bit_set == 1 then
            bytes[byte_idx] = bit.bor(bytes[byte_idx], bit.lshift(1, bit_idx));
        else
            bytes[byte_idx] = bit.band(bytes[byte_idx], bit.bnot(bit.lshift(1, bit_idx)));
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
	if (#args == 0 or args[1]:lower() ~= '/surgefx') then return;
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

--[[
    Incoming packet handler: 0x028 (Action Packet)
    Modifies the local animation ID only when the local player activates Spirit Surge.
--]]
ashita.events.register('packet_in', 'surgefx_packet_in', function(e)
    if (e.id == 0x00E and tracked_wyvern_id ~= nil) then
if (os.clock() <= surge_expire_time) then
local npc_id = struct.unpack('I4', e.data, 5);
if (npc_id == tracked_wyvern_id) then
local bytes = { string.byte(e.data, 1, #e.data) };
bytes[11] = 0x20;
local modified = string.char(unpack(bytes));
e.data_modified = modified;
pcall(function() e.data = modified; end);
tracked_wyvern_id = nil;
end
else
tracked_wyvern_id = nil;
end
return;
end
if (e.id ~= 0x028) then
return;
end

    local party = AshitaCore:GetMemoryManager():GetParty();
    if (party == nil) then
        return;
    end

    -- Verify the action was performed by the local player
    local my_server_id = party:GetMemberServerId(0);
    local actor_id     = struct.unpack('I4', e.data, 6);
    if (actor_id ~= my_server_id) then
        return;
    end

    -- Read action category (bits 82..85) and ability parameter ID (bits 86..101)
    local category = read_bits(e.data, 82, 4);
    local param    = read_bits(e.data, 86, 16);

    -- Rewrite the 12-bit visual animation ID (bits 191..202) exclusively for Spirit Surge
   if (category ~= 1 and param == SPIRIT_SURGE_PARAM_ID) then
local modified = write_bits(e.data, 191, 12, TARGET_ANIMATION_ID);
e.data_modified = modified;
pcall(function() e.data = modified; end);
local player_ent = GetPlayerEntity();
if (player_ent ~= nil and player_ent.PetTargetIndex ~= nil and player_ent.PetTargetIndex > 0) then
local pet_id = AshitaCore:GetMemoryManager():GetEntity():GetServerId(player_ent.PetTargetIndex);
if (pet_id ~= nil and pet_id > 0) then
tracked_wyvern_id = pet_id;
surge_expire_time = os.clock() + 3.0;
end
end
end
end);
