#include "NexoStory.h"

namespace
{
    TArray<FString> Strings(const FJsonObject& Row,const TCHAR* Key)
    {
        TArray<FString> Out;const TArray<TSharedPtr<FJsonValue>>* Values=nullptr;
        if(Row.TryGetArrayField(Key,Values))for(const TSharedPtr<FJsonValue>& V:*Values)Out.Add(V->AsString());
        return Out;
    }
}
namespace NexoStory
{
    bool ReadCatalog(const FJsonObject& Data,FNexoStoryCatalog& Out,FString& Error)
    {
        Out=FNexoStoryCatalog();
        const TArray<TSharedPtr<FJsonValue>>* Rows=nullptr;
        if(Data.TryGetArrayField(TEXT("chapters"),Rows))for(const TSharedPtr<FJsonValue>& Value:*Rows)
        {
            const TSharedPtr<FJsonObject> Row=Value->AsObject();if(!Row.IsValid())continue;
            FNexoStoryChapter C;Row->TryGetStringField(TEXT("world"),C.World);Row->TryGetStringField(TEXT("title"),C.Title);
            double Number=0;if(Row->TryGetNumberField(TEXT("chapter"),Number))C.Chapter=int32(Number);
            C.Intro=Strings(*Row,TEXT("intro"));C.Outro=Strings(*Row,TEXT("outro"));
            if(!C.World.IsEmpty())Out.Chapters.Add(C);
        }
        else Error+=TEXT("story.json: chapters fehlt. ");
        if(Data.TryGetArrayField(TEXT("npcs"),Rows))for(const TSharedPtr<FJsonValue>& Value:*Rows)
        {
            const TSharedPtr<FJsonObject> Row=Value->AsObject();if(!Row.IsValid())continue;
            FNexoStoryNpc N;Row->TryGetStringField(TEXT("id"),N.Id);Row->TryGetStringField(TEXT("name"),N.Name);N.Lines=Strings(*Row,TEXT("lines"));
            if(!N.Id.IsEmpty())Out.Npcs.Add(N);
        }
        if(Data.TryGetArrayField(TEXT("sideQuests"),Rows))for(const TSharedPtr<FJsonValue>& Value:*Rows)
        {
            const TSharedPtr<FJsonObject> Row=Value->AsObject();if(!Row.IsValid())continue;
            FNexoSideQuest Q;Row->TryGetStringField(TEXT("id"),Q.Id);Row->TryGetStringField(TEXT("world"),Q.World);
            Row->TryGetStringField(TEXT("title"),Q.Title);Row->TryGetStringField(TEXT("giver"),Q.Giver);
            const TArray<TSharedPtr<FJsonValue>>* Steps=nullptr;
            if(Row->TryGetArrayField(TEXT("steps"),Steps))for(const TSharedPtr<FJsonValue>& StepValue:*Steps)
            {
                const TSharedPtr<FJsonObject> StepRow=StepValue->AsObject();if(!StepRow.IsValid())continue;
                FNexoQuestStep S;StepRow->TryGetStringField(TEXT("kind"),S.Kind);StepRow->TryGetStringField(TEXT("text"),S.Text);
                for(const TCHAR* Key:{TEXT("target"),TEXT("npc"),TEXT("item"),TEXT("id")})if(S.Target.IsEmpty())StepRow->TryGetStringField(Key,S.Target);
                double Count=1;if(StepRow->TryGetNumberField(TEXT("count"),Count))S.Count=FMath::Clamp(int32(Count),1,999);
                Q.Steps.Add(S);
            }
            const TSharedPtr<FJsonObject>* Reward=nullptr;
            if(Row->TryGetObjectField(TEXT("reward"),Reward))
            {
                double Number=0;
                if((*Reward)->TryGetNumberField(TEXT("gold"),Number))Q.Reward.Gold=FMath::Clamp(int32(Number),0,1000000);
                if((*Reward)->TryGetNumberField(TEXT("xp"),Number))Q.Reward.Xp=FMath::Clamp(int32(Number),0,1000000);
                (*Reward)->TryGetStringField(TEXT("item"),Q.Reward.Item);
            }
            if(!Q.Id.IsEmpty())Out.SideQuests.Add(Q);
        }
        Out.bLoaded=Out.Chapters.Num()>0;
        return Out.bLoaded;
    }
}
