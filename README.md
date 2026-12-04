Addon Name: surgefx (Ashita v4)
GitHub Link: https://github.com/Surge54/surgefx
What it does:
Hooks incoming 0x028 (Action) packets locally when Spirit Surge (Param 29) is used and swaps the 12-bit visual animation ID (e.data_modified) for purely cosmetic customization.
Compliance notes:
• Strictly modifies incoming client-side visual data only (packet_in).
• Zero outgoing packet injection (packet_out is not used) and zero server commands/automation.
• Does not reveal hidden entities, alter collision, or provide any gameplay or informational advantage.
