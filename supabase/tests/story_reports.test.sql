begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('ann', 'ben');
select pg_temp.sign_in('ann');
select is(public.report_story('A rude story.'), true, 'A user can report a story');
select throws_ok(
  'select * from private.story_reports', '42501',
  'permission denied for table story_reports', 'Nobody can read reports'
);
select throws_ok(
  $$ select public.report_story('') $$, '23514',
  'new row for relation "story_reports" violates check constraint "story_reports_story_check"',
  'An empty one is refused'
);
select throws_ok(
  $$ select public.report_story(repeat('a', 601)) $$, '23514',
  'new row for relation "story_reports" violates check constraint "story_reports_story_check"',
  'And one that is longer than any story'
);
select is(public.report_story('Again.'), true, 'A few more a day are fine')
from generate_series(1, 4);
select is(public.report_story('Too much.'), false, 'But not any number');
select pg_temp.sign_in('ben');
select is(public.report_story('Hm.'), true, 'Everyone has their own limit');

select pg_temp.sign_out();
update private.story_reports set reported_on = reported_on - 366 where story = 'Again.';
select pg_temp.sign_in('ben');
select public.report_story('Hm again.');
select pg_temp.sign_out();
select set_eq(
  'select story from private.story_reports', array['A rude story.', 'Hm.', 'Hm again.'],
  'Reports go after a year'
);

select pg_temp.sign_out();
select set_config('role', 'anon', true);
select throws_ok(
  $$ select public.report_story('Hello') $$, '42501',
  'permission denied for function report_story', 'Only users can report'
);

select pg_temp.sign_out();
select * from finish();
rollback;
