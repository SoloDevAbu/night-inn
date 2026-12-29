-- A win stays a win. Whoever leaves a group takes their nights along, and must
-- not take away what the others have reached before they collect their reward.
alter table public.challenges add column is_won boolean not null default false;

-- Runs after nights were added, or after a target fell because somebody left.
create function private.note_win() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  -- Two members who bring in the last nights at once have to count each other.
  -- With `for update`, each would wait for the other one's nights.
  perform from public.challenges
  where group_id = new.group_id and week = new.week
  for no key update;
  update public.challenges as challenge set is_won = true
  where group_id = new.group_id and week = new.week and not is_won
    and target <= (
      select sum(nights) from public.challenge_progress as progress
      where progress.group_id = new.group_id and progress.week = new.week
    );
  return null;
end;
$$;

create trigger note_win after insert or update on public.challenge_progress
  for each row execute function private.note_win();

create trigger note_win after update of target on public.challenges
  for each row when (new.target < old.target) execute function private.note_win();
