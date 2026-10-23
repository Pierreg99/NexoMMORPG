#include "NexoRules.h"
#include <cassert>
#include <iostream>
#include <limits>
int main()
{
    using namespace NexoRules;
    for(int b=0;b<11;++b) for(int x=-24;x<=24;x+=3) for(int y=-24;y<=24;y+=3)
    {
        if(!InWalkArea(x,y)) continue;
        const auto type=static_cast<Biome>(b);
        assert(std::isfinite(Height(type,x,y)));
        assert(Height(type,x,y)==Height(type,x,y));
        const double slope=std::abs(Height(type,x+.1,y)-Height(type,x,y))/.1;
        assert(slope < .75); // walkable slopes inside the bounded arena
    }
    Progress p;
    assert(InWalkArea(0,0));assert(InWalkArea(24,0));assert(!InWalkArea(24,24));
    assert(!Activate(p,-1,0)); assert(!Activate(p,3,0)); assert(!Activate(p,0,2.6));
    assert(!Activate(p,0,-1)); assert(!Activate(p,0,std::numeric_limits<double>::quiet_NaN()));
    assert(!Claim(p,0));
    for(int i=0;i<3;++i){assert(Activate(p,i,2.5));assert(!Activate(p,i,0));}
    assert(!Claim(p,3.1));assert(Claim(p,3));assert(!Claim(p,0));
    assert(CanCast(10,10));assert(!CanCast(9,10));assert(CooldownRemaining(12,10)==0);
    assert(!CanCast(std::numeric_limits<double>::infinity(),0));
    assert(!EndworldUnlocked(p,p,Progress{}));assert(EndworldUnlocked(p,p,p));
    assert(DamagedHealth(100,30,false)==70);assert(DamagedHealth(100,30,true)==100);
    assert(DamagedHealth(10,30,false)==0);assert(DamagedHealth(80,-30,false)==80);
    std::cout << "PASS native terrain, bounded walkable slopes, distance checks, unique anchors/rewards and cooldowns\n";
}
