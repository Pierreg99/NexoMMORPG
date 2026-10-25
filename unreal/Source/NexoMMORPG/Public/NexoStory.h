#pragma once
#include "CoreMinimal.h"
#include "Dom/JsonObject.h"

// Content/Data/story.json: chapter texts per region, NPC lines and side quests with steps and rewards.
struct FNexoStoryChapter { FString World, Title; int32 Chapter = 0; TArray<FString> Intro, Outro; };
struct FNexoStoryNpc { FString Id, Name; TArray<FString> Lines; };
// A step is {"kind","text",...}; Target and Count come from the optional "target"/"npc"/"item"/"id" and "count" fields.
struct FNexoQuestStep { FString Kind, Text, Target; int32 Count = 1; };
struct FNexoQuestReward { int32 Gold = 0, Xp = 0; FString Item; };
struct FNexoSideQuest { FString Id, World, Title, Giver; TArray<FNexoQuestStep> Steps; FNexoQuestReward Reward; };
struct FNexoStoryCatalog
{
    TArray<FNexoStoryChapter> Chapters;
    TArray<FNexoStoryNpc> Npcs;
    TArray<FNexoSideQuest> SideQuests;
    bool bLoaded = false;
    const FNexoStoryChapter* Chapter(const FString& World) const { return Chapters.FindByPredicate([&](const FNexoStoryChapter& C){return C.World==World;}); }
    const FNexoStoryNpc* Npc(const FString& Id) const { return Npcs.FindByPredicate([&](const FNexoStoryNpc& N){return N.Id==Id;}); }
    const FNexoSideQuest* Quest(const FString& Id) const { return SideQuests.FindByPredicate([&](const FNexoSideQuest& Q){return Q.Id==Id;}); }
};

namespace NexoStory
{
    bool ReadCatalog(const FJsonObject& Data, FNexoStoryCatalog& Out, FString& Error);

    // Pure side-quest state machine. Talking to the giver offers/accepts the quest; matching events advance the
    // current step by one count; after the last step the quest waits for the giver and pays its reward once.
    enum class EQuestStatus : uint8 { NotStarted, Active, ReadyToTurnIn, Completed };
    struct FQuestProgress { EQuestStatus Status = EQuestStatus::NotStarted; int32 Step = 0, Count = 0; };
    struct FQuestEvent { FString Kind, Target; int32 Amount = 1; };
    enum class ETransition : uint8 { None, Accepted, Progressed, StepCompleted, ReadyToTurnIn, Rewarded };

    inline bool Matches(const FNexoQuestStep& Step, const FQuestEvent& Event)
    { return Step.Kind == Event.Kind && (Step.Target.IsEmpty() || Step.Target == Event.Target); }
    inline ETransition Advance(const FNexoSideQuest& Quest, FQuestProgress& P, const FQuestEvent& Event)
    {
        const bool bTalkToGiver = Event.Kind == TEXT("talk") && Event.Target == Quest.Giver;
        switch (P.Status)
        {
        case EQuestStatus::NotStarted:
            if (!bTalkToGiver) return ETransition::None;
            P = {Quest.Steps.IsEmpty() ? EQuestStatus::ReadyToTurnIn : EQuestStatus::Active, 0, 0};
            return ETransition::Accepted;
        case EQuestStatus::Active:
        {
            if (!Quest.Steps.IsValidIndex(P.Step) || !Matches(Quest.Steps[P.Step], Event) || Event.Amount <= 0) return ETransition::None;
            P.Count += Event.Amount;
            if (P.Count < FMath::Max(1, Quest.Steps[P.Step].Count)) return ETransition::Progressed;
            P.Count = 0; ++P.Step;
            if (P.Step < Quest.Steps.Num()) return ETransition::StepCompleted;
            P.Status = EQuestStatus::ReadyToTurnIn; return ETransition::ReadyToTurnIn;
        }
        case EQuestStatus::ReadyToTurnIn:
            if (!bTalkToGiver) return ETransition::None;
            P.Status = EQuestStatus::Completed; return ETransition::Rewarded;
        default: return ETransition::None;
        }
    }
    inline const FNexoQuestStep* CurrentStep(const FNexoSideQuest& Quest, const FQuestProgress& P)
    { return P.Status == EQuestStatus::Active && Quest.Steps.IsValidIndex(P.Step) ? &Quest.Steps[P.Step] : nullptr; }
}
