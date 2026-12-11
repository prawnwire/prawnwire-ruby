# frozen_string_literal: true

require 'bundler/gem_tasks'
require 'rake/testtask'
require 'rubocop/rake_task'

Rake::TestTask.new(:test) do |task|
  task.libs << 'test'
  task.pattern = 'test/**/*_test.rb'
end

RuboCop::RakeTask.new

desc 'Check the RBS signatures'
task :rbs do
  sh 'bundle exec rbs -I sig validate'
end

task default: %i[test rubocop rbs]
