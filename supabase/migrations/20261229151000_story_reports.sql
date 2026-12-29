-- Stories by the AI that a user found offensive, for the owner of the app to
-- look at. Google Play asks for a way to report them inside the app.

create table private.story_reports (
  id uuid primary key default gen_random_uuid(),
  -- Only the text, because it is all that the owner needs to judge it. Whose
  -- night it was about is not kept.
  story text not null check (length(story) between 1 and 600),
  reported_on date not null default (now() at time zone 'utc')::date
);

create index on private.story_reports (reported_on);
alter table private.story_reports enable row level security;

-- Returns false once the user has sent 5 today, or all users 1000.
create function public.report_story(story text) returns boolean
language plpgsql security definer set search_path = ''
as $$
begin
  if not public.count_function_use(private.signed_in_user(), 'report_story', 5, 1000) then
    return false;
  end if;
  delete from private.story_reports where id in (
    select id from private.story_reports
    where reported_on < (now() at time zone 'utc')::date - 365
    for update skip locked
  );
  insert into private.story_reports (story) values (report_story.story);
  return true;
end;
$$;

grant execute on function public.report_story(text) to authenticated;
