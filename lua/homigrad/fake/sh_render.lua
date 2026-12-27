local Angle, Vector, AngleRand, VectorRand, math, hook, util, game = Angle, Vector, AngleRand, VectorRand, math, hook, util, game
local IsValid, math_Clamp = IsValid, math.Clamp

--\\ Smooth UnRagdoll
	local vecSmall = Vector(0.01, 0.01, 0.01)
	function hg.SmoothUnfake(ent, ply)
		-- Drawn as himself: this would blend every bone with itself. Our own head still gets hidden here
		if ent == ply and ply ~= lply then return end

		if ply.gettingup and (ply.gettingup + 1 - CurTime()) > 0 and IsValid(ply) then
			for i = 0, ent:GetBoneCount() - 1 do
				local m1 = ent:GetBoneMatrix(i)
				local m2 = ply:GetBoneMatrix(i)

				if not m1 or not m2 then continue end

				local k = math_Clamp(1 - (ply.gettingup + 0.8 - CurTime()) / 0.8, 0, 1)

				local q1 = Quaternion()
				q1:SetMatrix(m1)

				local q2 = Quaternion()
				q2:SetMatrix(m2)

				local q3 = q1:SLerp(q2, k)

				local newmat = Matrix()
				newmat:SetTranslation(LerpVector(k, m1:GetTranslation(), m2:GetTranslation()))
				newmat:SetAngles(q3:Angle())
				newmat:SetScale(m1:GetScale())

				if i == ent:LookupBone("ValveBiped.Bip01_Head1") and lply == GetViewEntity() and lply == ply then
					newmat:SetScale(vecSmall)
					//ply.headm = newmat
				end

				ent:SetBoneMatrix(i, newmat)
				ply:SetBoneMatrix(i, newmat)
			end
		end
	end
--//
--\\ Arm IK once per frame
	-- A player gets drawn several times per frame (view, shadow maps, mirrors) and the arms come out the same
	-- every time. Remember the bones that were set on the first draw and only put them back on the others.
	-- This wraps the call and not hg.MainTPIKFunction itself, so it also works for addons that replace it.
	local entMeta = FindMetaTable("Entity")
	local armPoses = {}
	local recording, setBoneMatrix

	if CLIENT then
		hook.Add("EntityRemoved", "hg_arm_poses", function(ent) armPoses[ent] = nil end)
	end

	local function recordBone(ent, bone, matrix)
		setBoneMatrix(ent, bone, matrix)

		local n = recording.n + 1
		recording.n = n

		local set = recording[n]
		if set then
			set.ent, set.bone = ent, bone
			set.matrix:Set(matrix)
		else
			recording[n] = {ent = ent, bone = bone, matrix = Matrix(matrix)}
		end
	end

	-- In these cases the function moves more than the arms, or moves them on every draw
	local function canReuseArms(ply, wep)
		return ply ~= lply and lply:GetNWEntity("spect") ~= ply
			and not (IsValid(wep) and wep.blockingR)
			and not ply.zmanipstart and not ply:InVehicle()
			and not ply:GetNetVar("headcrab") and not IsValid(ply:GetNetVar("carryent2"))
	end

	local function solveArms(ent, ply, wep)
		if recording or not ply:IsPlayer() or not canReuseArms(ply, wep) then
			return hg.MainTPIKFunction(ent, ply, wep)
		end

		local pose, frame = armPoses[ply], FrameNumber()
		if not pose then
			pose = {draws = 0}
			armPoses[ply] = pose
		end

		if pose.frame == frame then
			pose.draws = pose.draws + 1

			if not pose.ready or pose.wep ~= wep or pose.ent ~= ent then
				return hg.MainTPIKFunction(ent, ply, wep)
			end

			for i = 1, pose.n do
				local set = pose[i]
				set.ent:SetBoneMatrix(set.bone, set.matrix)
			end

			return
		end

		local drawnOnce = pose.draws < 2 -- last frame, no need to record then
		pose.frame, pose.wep, pose.ent, pose.n, pose.draws, pose.ready = frame, wep, ent, 0, 1, false
		if drawnOnce then return hg.MainTPIKFunction(ent, ply, wep) end

		local lerp_lh, lerp_rh, lerphand = ply.lerp_lh, ply.lerp_rh, IsValid(wep) and wep.lerphand or 0

		recording, setBoneMatrix = pose, entMeta.SetBoneMatrix
		entMeta.SetBoneMatrix = recordBone
		local ok, err = pcall(hg.MainTPIKFunction, ent, ply, wep)
		entMeta.SetBoneMatrix = setBoneMatrix
		recording = nil

		if not ok then error(err, 0) end

		-- Hands that are moving to or from the gun advance a bit on every draw, they would become slower
		pose.ready = lerp_lh == ply.lerp_lh and lerp_rh == ply.lerp_rh
			and math.abs(lerphand - (IsValid(wep) and wep.lerphand or 0)) < 0.01
	end
--//
--\\ DrawPlayerRagdoll
	local hg_ragdollcombat = ConVarExists("hg_ragdollcombat") and GetConVar("hg_ragdollcombat") or CreateConVar("hg_ragdollcombat", 0, {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Toggle ragdoll combat-like ragdoll mode (walking, running in ragdoll, etc.)", 0, 1)
	
	function hg.RagdollCombatInUse(ply)
		return hg_ragdollcombat:GetBool() and IsValid(ply.FakeRagdoll)
	end
	
	local hg_firstperson_ragdoll = ConVarExists("hg_firstperson_ragdoll") and GetConVar("hg_firstperson_ragdoll") or CreateConVar("hg_firstperson_ragdoll", "0", FCVAR_ARCHIVE, "Toggle first-person ragdoll camera view", 0, 1) --!! unused??
	local hg_firstperson_death = ConVarExists("hg_firstperson_death") and GetConVar("hg_firstperson_death") or CreateClientConVar("hg_firstperson_death", "0", true, false, "Toggle first-person death camera view", 0, 1)
	local hg_thirdperson = ConVarExists("hg_thirdperson") and GetConVar("hg_thirdperson") or CreateConVar("hg_thirdperson", 0, {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Toggle third-person camera view", 0, 1)
	local hg_gopro = ConVarExists("hg_gopro") and GetConVar("hg_gopro") or CreateClientConVar("hg_gopro", "0", true, false, "Toggle GoPro-like camera view", 0, 1)
	local hg_deathfadeout = CreateClientConVar("hg_deathfadeout", "1", true, true, "Toggle screen fade and sound mute on death", 0, 1)

	local vector_full = Vector(1, 1, 1)
	local vector_small = Vector(0.01, 0.01, 0.01)
	local angfuck = Angle()

	function DrawPlayerRagdoll(ent, ply) --// actually not only ragdoll render but player too
		if ply.prevragdoll_index != nil and ply.prevragdoll_index != ply.ragdoll_index and ply.ragdoll_index == 0 then
			//print(ply.ragdoll_index, ply.prevragdoll_index, Entity(ply.ragdoll_index))

			ply.gettingup = CurTime()
			ply.OldRagdoll = Entity(ply.prevragdoll_index)
			ply.FakeRagdollOld = ply.OldRagdoll
		end
		ply.prevragdoll_index = ply.ragdoll_index

		local wep = ply.GetActiveWeapon and ply:GetActiveWeapon()

		local lkp = ent.LookupBone and ent:LookupBone("ValveBiped.Bip01_Head1")
		if !ent.GetManipulateBoneScale or !lkp then return end

		if IsValid(ply.OldRagdoll) then
			ply:SetupBones()
		end

		hg.RenderWeapons(ent, ply)

		ent:SetupBones()

		solveArms(ent, ply, wep)

		if IsValid(ply.OldRagdoll) then
			hg.SmoothUnfake(ent, ply)
		end

		if ply:GetNetVar("handcuffed", false) then hg.CuffedAnim(ent, ply) end

		if IsValid(wep) then
			//if wep.isTPIKBase then hg.RenderTPIKBase(ent, ply, wep) end
			//if wep.ismelee then hg.RenderMelees(ent, ply, wep) end
			if wep.DrawWorldModel2 then wep:DrawWorldModel2() end
		end

		local armors = ply:GetNetVar("Armor") or ent.PredictedArmor
		local hideArmorRender = ply:GetNetVar("HideArmorRender", false) or ent.PredictedHideArmorRender
		if armors and next(armors) and not hideArmorRender then
			RenderArmors(ply, armors, ent)
		end

		hg.RenderBandages(ent, ply)

		hg.RenderTourniquets(ent, ply)

		hg.GoreCalc(ent, ply)

		--local current = ent:GetManipulateBoneScale(lkp)
		local fountains = GetNetVar("fountains") or {}
		local wawanted = (GetViewEntity() != ply) and !fountains[ent] and (!(!lply:Alive() and lply:GetNWEntity("spect") == ply and viewmode == 1) and !(hg_firstperson_death:GetBool() and follow == ent)) and vector_full or vector_small
		--print(ent, wawanted, GetViewEntity(), ply, (GetViewEntity() != ply), !fountains[ent], !(!lply:Alive() and lply:GetNWEntity("spect") == ply and viewmode == 1))
		--if !current:IsEqualTol(wawanted, 0.01) then
			--ent:ManipulateBoneScale(lkp, wawanted)
			local mat = ent:GetBoneMatrix(lkp)
			if !(Glide and Glide.Camera and !Glide.Camera.isInFirstPerson and lply == ply and lply:InVehicle() and hg.NoCameraInCar(lply:GetVehicle())) then
				if (!hg_thirdperson:GetBool() and !hg_gopro:GetBool() and (ent == ply or (!hg_ragdollcombat:GetBool() or hg_firstperson_ragdoll:GetBool()))) or (hg_firstperson_death:GetBool() and follow == ent) then
					mat:SetScale(wawanted)
				end
			end
			--angfuck[3] = -GetViewPunchAngles2()[2] - GetViewPunchAngles3()[2]

			--local _, ang = LocalToWorld(vector_origin, angfuck, vector_origin, mat:GetAngles())
			--mat:SetAngles(ang)

			hg.bone_apply_matrix(ent, lkp, mat)
		--end

		--hg.CoolGloves(ent, ply, wep)

		hg.ProjectilesDraw(ent, ply)

		if ply:GetNetVar("headcrab") then hg.RenderHeadcrab(ent, ply) end
	end
--//