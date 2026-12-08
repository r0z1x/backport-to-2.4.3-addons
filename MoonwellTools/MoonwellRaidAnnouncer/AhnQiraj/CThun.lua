-- Server-driven boss registration. spellIds from boss_cthun.cpp.
-- Eye phase -> Body phase -> Weakened are pushed by the server as phase changes.

MoonwellRaidAnnouncer:RegisterServerCasts("C'Thun", "Ahn'Qiraj", {
	sections = {
		{ header = "Eye of C'Thun", casts = {
			26134, -- Eye Beam (Green Beam)
			26029, -- Dark Glare
		}},
		{ header = "Body of C'Thun", casts = {
			26332, -- Mouth Tentacle (swallow)
			26143, -- Mind Flay
			{ 3391, off = true }, -- Thrash: extra-attack filler
		}},
	},
})
