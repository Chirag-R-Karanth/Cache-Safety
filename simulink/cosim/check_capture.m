function check_capture(mode,events,led,result,cycles,retired,services,misses)
assert(bitget(uint16(events),10)==1,'Not complete');
assert(bitget(uint16(events),8)==0,'Trap');
assert(bitand(bitshift(uint16(events),-10),3)==mode,'Mode mismatch');
assert(result==hex2dec('13be1'),'Wrong result');
assert(led==7 && misses==2 && services>=10 && retired>0 && cycles>retired,'Counter or LED mismatch');
end
