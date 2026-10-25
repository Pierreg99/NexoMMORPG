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
    assert(DamagedHealth(150,30,false,180)==120);assert(DamagedHealth(200,0,false,180)==180);
    assert(LevelForXp(0)==1 && XpForLevel(1)==0 && XpForLevel(2)==80 && LevelForXp(79)==1 && LevelForXp(80)==2);
    assert(XpForLevel(3)==200 && LevelForXp(200)==3);
    for(int level=1;level<MaxLevel;++level){assert(XpForLevel(level+1)>XpForLevel(level));assert(LevelForXp(XpForLevel(level+1)-1)==level);}
    assert(LevelForXp(1LL<<40)==MaxLevel && XpForLevel(99)==XpForLevel(MaxLevel));
    assert(MaxHealth(1)==100 && DamageScale(1)==1 && MaxHealth(99)==MaxHealth(MaxLevel) && DamageScale(-5)==1);
    assert(PatrolReward(0)==20 && PatrolReward(11)==86 && PatrolReward(40)==86);
    {
        const GroundLayers Flat=Layers(Biome::Forest,0,0,1.), Steep=Layers(Biome::Forest,0,0,.4), SnowSlope=Layers(Biome::Snow,0,0,.78);
        assert(Flat.Rock<.05 && Steep.Rock>.95 && SnowSlope.Rock<Layers(Biome::Forest,0,0,.78).Rock);
        assert(Flat.Wet==0.);
        int shore=0;
        for(int x=0;x<=70;++x)
        {
            const double h=Height(Biome::Coast,x,0),wet=Layers(Biome::Coast,x,0,1.).Wet;
            if(h<-.6){assert(wet>.99);++shore;}
            if(h>.2) assert(wet==0.);
        }
        assert(shore>0);
        for(int x=-60;x<=60;x+=7){const GroundLayers L=Layers(Biome::Marsh,x,x*.7,.9);assert(L.Rock>=0&&L.Rock<=1&&L.Wet>=0&&L.Wet<=1&&L.Patch>=0&&L.Patch<=1);}
    }
    assert(PatrolCount(0)==3 && PatrolCount(4)==4 && PatrolCount(11)==5 && PatrolHealth(4)==88 && PatrolDamage(11)==17);
    std::cout << "PASS native terrain, bounded walkable slopes, distance checks, unique anchors/rewards, cooldowns and the 30-level experience curve\n";
}
