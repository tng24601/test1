---------------------------------------------------------
-- Lua dirty version of sx to send via XMODEM
-- * only works for 128-byte payload
-- * and ttyUSB0
---------------------------------------------------------

rs232 = require("rs232")

-- XMODEM constant
SOH = 0x01
STX = 0x02
EOT = 0x04
ACK = 0x06
NAK = 0x15
CAN = 0x18
CTRLZ = 0x1A

XMODEM_DATA_LEN = 128

local p, e = rs232.port("/dev/ttyUSB0", {
	baud_rate = "_115200",
	data_bits = "_8",
	parity = "NONE",
	stop_bits = "_1",
	flow_control = "OFF",
	rts = "ON",
})

-------------------------------------------------------------
-- return crc-16 XMODEM
-------------------------------------------------------------
local cal_crc = function(data)
	local crc = 0x0000 -- init CRC value
	local polynomial = 0x1021 -- xmodem polynomail
	local len = #data

	for j = 1, len do
		crc = crc ~ (string.byte(data, j) << 8)

		for i = 0, 7 do
			if (crc & 0x8000) > 0 then
				crc = (crc << 1) ~ polynomial
			else
				crc = (crc << 1)
			end
			crc = crc & 0xFFFF
		end
	end
	return crc
end

-------------------------------------------------------------
-- Send 1 packet
-------------------------------------------------------------
local send1pkt = function(pktnum, payload)
	local data = "\x01" -- SOH
	data = data .. string.char(pktnum) .. (string.char((pktnum ~ 0xff) & 0xff)) -- id bar_id

	-- 128-byte payload
	for i = 1, XMODEM_DATA_LEN do
		data = data .. string.sub(payload, i, i)
	end

	local pkt_crc = cal_crc(string.sub(data, 4, 4 + XMODEM_DATA_LEN))
	data = data .. string.char((pkt_crc >> 8) & 0xFF) .. string.char(pkt_crc & 0xFF) -- high byte first

	--print(data)
	print(string.format("send pkt: %02X", string.byte(string.sub(data, 2, 2))))
	print(string.format("SOH = %d", string.byte(string.sub(data, 1, 1))))
	print(string.format("id = %d", string.byte(string.sub(data, 2, 2))))
	print(string.format("cid = %d", string.byte(string.sub(data, 3, 3))))
	print(
		string.format(
			"data1 = %02X, %02X, %02X, %02X",
			string.byte(string.sub(data, 4, 4)),
			string.byte(string.sub(data, 5, 5)),
			string.byte(string.sub(data, 6, 6)),
			string.byte(string.sub(data, 7, 7))
		)
	)

	for i = 1, XMODEM_DATA_LEN + 5 do
		p:write(string.sub(data, i, i))
		-- os.execute("sleep 0.5")
	end
end

-----------------------------------------------------------
-- main
-----------------------------------------------------------
p:open()

-- read file data
if arg[1] == nil then
	print("Usage: lua lsx.lua <file.bin>")
	return
end

print(arg[1])
local f = io.open(arg[1], "rb")
if f == nil then
	print("Error: file open error")
	return
end

data = f:read("*a")
print(#data .. " bytes")
f:close()

print("Starts")
local sync

local loopbackpkt = ""
for i = 1, 128 do
	loopbackpkt = loopbackpkt .. string.char(i)
end

for i = 1, #data, XMODEM_DATA_LEN do
	local pkt_payload = string.sub(data, i, i + XMODEM_DATA_LEN - 1)
	if #pkt_payload < XMODEM_DATA_LEN then
		pkt_payload = pkt_payload .. string.rep("\x1A", XMODEM_DATA_LEN - #pkt_payload)
	end
	-- for i = 1, 3 do
	p:write(string.char(SOH))
	p:write(pkt_payload)
	--p:write(loopbackpkt)

	sync = p:read(1, 5000)
	if sync == nil then
		print("Timeout")
		return
	elseif sync == string.char(ACK) then
		print("ACKed" .. math.floor(i / 128))
	elseif sync == string.char(NAK) then
		print("NAKed")
		return
	else
		print("received " .. string.format("%02X", string.byte(sync)))
	end
	os.execute("sleep 0.08")
end
p:write(string.char(EOT))
--p:write(loopbackpkt)

print("end")
p:close()

return

-----------------------------------------------------------------------------
-- p:flush()
-- ch = p:read(1, 1000) -- 0.1 sec timeout
--
-- if ch == "C" then
-- 	print("got C")
-- end
--
-- print("received something:" .. ch)
--
-- -- starts sending packets
-- for i = 1, #data, XMODEM_DATA_LEN do
-- 	local pkt_payload = string.sub(data, i, i + XMODEM_DATA_LEN - 1)
-- 	if #pkt_payload < XMODEM_DATA_LEN then
-- 		pkt_payload = pkt_payload .. string.rep("\x1A", XMODEM_DATA_LEN - #pkt_payload)
-- 	end
--
-- 	send1pkt(math.floor(i / XMODEM_DATA_LEN), pkt_payload)
-- 	-- wait for ACK or EOT
-- 	ch = p:read(1, 5000)
--
-- 	if ch == string.char(ACK) then
-- 		print("Got ACK, send next pkt")
-- 		p:write(string.char(ACK))
-- 	elseif ch == string.char(NAK) or ch == string.char(CAN) then
-- 		print("Got NAK, send EOT")
-- 		p:write(string.char(EOT))
-- 		p:close()
-- 		return
-- 	elseif ch == nil then
-- 		print("Got nil instead of ACK/NAK")
-- 		p:write(string.char(EOT))
-- 		p:close()
-- 		return
-- 	else
-- 		print("didn't get ACK/NAK/CAN but got: " .. string.format("%02X", string.byte(ch)))
-- 	end
-- end
--
-- p:close()
